/// The app's shared-element flight: a card's cover detaches and lands where
/// the detail page presents it, so a push answers "this card became this
/// page" and a pop returns the cover to the card it came from.
///
/// Flutter's own [Hero] cannot do this here: the cards live in a shell
/// branch's navigator and the detail pages are pushed on the root navigator,
/// and hero flights never cross navigators. The flight is therefore drawn as
/// a ghost in the root overlay, driven by the pushed route's own animation —
/// the same movement window `PlSharedAxisPage` plays — so the push needs no
/// new timing of its own and a reduced-motion or TV build (where the route
/// strips movement) never sees one.
///
/// The three pieces a flow wires:
///
/// - [PlSharedElementSource] wraps a card's cover and names it with a tag.
/// - [PlSharedElementTarget] wraps the detail page's cover slot with the
///   same tag; with `reveal: true` the slot stays hidden until the ghost
///   hands over and then tone-fades in.
/// - [capturePlFlight] runs at the card's own tap, just before the push:
///   it snapshots the cover's on-screen rect and stages the handoff.
///
/// A `PlFlightObserver` (one per window, installed beside the window's route
/// observer) binds the staged handoff to the route the push creates and
/// drives the ghost. A flow that skips any piece simply pushes without a
/// flight — the page transition alone still plays.
///
/// The ghost is a rect and an already-cached image: no per-frame decoding,
/// no filters, one `RepaintBoundary`. See `docs/ai/MOTION_STANDARD.md`
/// §6 for the red line this exists to keep.
library;

import 'dart:async';

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:pure_live/app/configuration/env.dart';
import 'package:pure_live/shared/motion/pl_motion.dart';

/// The fraction of a push flight where the ghost hands over to the page's
/// own cover: the ghost fades out from here, and a revealing target tone-
/// fades in. Early enough that the handoff reads as one element, late
/// enough that the arriving page is already in place.
const double _kHandoverAt = 0.6;

/// How long a staged handoff waits for its push before it is dropped. A
/// capture runs in the same tap as the push, so anything slower means the
/// push never happened (a window took the room, a deep link replaced it).
const Duration _kPendingTtl = Duration(milliseconds: 400);

/// Rect of the render box a [GlobalKey] points at, in the window's global
/// coordinates; null when the widget is gone, unattached or not laid out.
Rect? _rectOf(GlobalKey key) {
  final context = key.currentContext;
  if (context == null) return null;
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// Whether [node] sits inside [ancestor]'s subtree — how a card's tap picks
/// its own cover when several mounted cards carry the same tag (the same
/// room listed by two branches whose pages both stay mounted).
bool _isUnder(Element node, Element ancestor) {
  if (identical(node, ancestor)) return true;
  var found = false;
  node.visitAncestorElements((element) {
    if (identical(element, ancestor)) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// A registered cover. The entry holds the source's state, so its identity
/// is stable across the card's rebuilds and the image it names is read live
/// (a card whose picture changes mid-mount still stages the current one).
final class _SourceEntry {
  const _SourceEntry(this.state);

  final _PlSharedElementSourceState state;

  GlobalKey get key => state.coverKey;
  ImageProvider<Object> get image => state.widget.image;
  Element get element => state.context as Element;
}

/// A registered landing slot; same live-read shape as [_SourceEntry].
final class _TargetEntry {
  const _TargetEntry(this.state);

  final _PlSharedElementTargetState state;

  GlobalKey get key => state.slotKey;
  String? get tag => state.widget.tag;
  BorderRadius get radius => state.widget.radius ?? BorderRadius.circular(DsTheme.of(state.context).radii.card);
  bool get reveal => state.widget.reveal;
}

/// What a tap stages for the next push: the source's identity and the rect
/// it was shown at.
final class _Handoff {
  const _Handoff({
    required this.tag,
    required this.image,
    required this.sourceRect,
    required this.sourceRadius,
    required this.source,
  });

  final String tag;
  final ImageProvider<Object> image;
  final Rect sourceRect;
  final BorderRadius sourceRadius;
  final _SourceEntry source;
}

enum _FlightDirection { push, pop }

/// One bound flight: the ghost's payload, the route whose animation drives
/// it, and the overlay entry that draws it. All state is coordinator-owned;
/// the flight only knows how to listen and how to come down.
final class _Flight {
  _Flight({required this.handoff, required this.route, required this.direction, required this.animation});

  final _Handoff handoff;
  final Route<Object?> route;
  final _FlightDirection direction;

  /// The route's own transition animation, held from the bind — the base
  /// `Route` type does not expose it, and a flight only ever rides the
  /// `TransitionRoute` its push created.
  final Animation<double> animation;

  OverlayEntry? entry;
  PlFlightCoordinator? _coordinator;

  /// Whether the flight reached its end: only a landed push spawns a
  /// reverse flight on pop — a mid-air pop keeps its own ghost travelling
  /// back down instead of drawing two.
  bool landed = false;

  void bind(PlFlightCoordinator coordinator) {
    _coordinator = coordinator;
    animation.addStatusListener(_onStatus);
    animation.addListener(_onTick);
  }

  void unbind() {
    animation.removeStatusListener(_onStatus);
    animation.removeListener(_onTick);
  }

  void _onStatus(AnimationStatus status) {
    final coordinator = _coordinator;
    if (coordinator == null) return;
    switch (status) {
      case AnimationStatus.completed:
        if (direction == _FlightDirection.push) {
          // The arrival finished: the ghost has faded over the page's own
          // cover, and the binding stays so a later pop can fly back.
          landed = true;
          _takeGhostDown();
        } else {
          // A pop flight whose animation ran back up to 1: the pop was
          // vetoed (a predictive-back cancel). The route stays; the ghost
          // goes with the flight.
          _takeGhostDown();
          coordinator._endFlight(this);
        }
      case AnimationStatus.dismissed:
        landed = true;
        _takeGhostDown();
        coordinator._endFlight(this);
      // A flight rides a TransitionRoute's animation, which only walks
      // forward and back — the two remaining statuses need no arm.
      case AnimationStatus.forward:
      case AnimationStatus.reverse:
        break;
    }
  }

  void _onTick() {
    final coordinator = _coordinator;
    if (coordinator == null) return;
    final t = animation.value.clamp(0.0, 1.0);
    coordinator.reportProgress(handoff.tag, direction == _FlightDirection.push ? t : 1 - t);
  }

  void _takeGhostDown() {
    final ghost = entry;
    if (ghost != null && ghost.mounted) ghost.remove();
  }
}

/// The per-window bookkeeper behind the flights: sources and targets check
/// in here, a tap stages a handoff here, and the window's `PlFlightObserver`
/// binds staged handoffs to pushed routes here.
///
/// One per window (the window's scope overrides its provider): the observer
/// must belong to exactly one navigator, and the overlay the ghosts draw on
/// is that navigator's own.
final class PlFlightCoordinator {
  final Map<String, List<_SourceEntry>> _sources = {};
  final Map<String, _TargetEntry?> _targets = {};
  final Map<String, ValueNotifier<double>> _progress = {};
  final Map<Route<Object?>, _Flight> _routeFlights = {};

  _Handoff? _pending;
  Timer? _pendingTimer;

  /// The progress of the tag's current flight: 0 while the ghost lifts, and
  /// settled at 1 after it ends. Revealing targets read this to know when
  /// to show the slot's own content. The notifiers outlive their flights so
  /// a target that mounted late still reads the settled answer.
  ValueNotifier<double> progressFor(String tag) => _progress.putIfAbsent(tag, () => ValueNotifier<double>(0));

  // -- sources ----------------------------------------------------------------

  /// Adds a cover under [tag]. The list keeps every mounted instance; the
  /// ancestry check at capture time picks the tapped one.
  void _addSource(String tag, _SourceEntry entry) {
    _sources.putIfAbsent(tag, () => []).add(entry);
  }

  void _removeSource(String tag, _SourceEntry entry) {
    final entries = _sources[tag];
    if (entries == null) return;
    entries.remove(entry);
    if (entries.isEmpty) _sources.remove(tag);
  }

  /// The cover under [tag] that sits inside [context]'s subtree — the card
  /// the tap came from, not a same-tagged card on another branch.
  _SourceEntry? _sourceUnder(String tag, Element context) {
    for (final entry in _sources[tag] ?? const <_SourceEntry>[]) {
      if (_isUnder(entry.element, context)) return entry;
    }
    return null;
  }

  /// The cover a pop returns to: the one that launched the flight first,
  /// else any mounted instance whose rect is on screen.
  _SourceEntry? _sourceForPop(_Flight flight) {
    final launched = flight.handoff.source;
    if (launched.state.mounted && _rectOf(launched.key) != null) return launched;
    for (final entry in _sources[flight.handoff.tag] ?? const <_SourceEntry>[]) {
      final rect = _rectOf(entry.key);
      if (rect != null && !rect.isEmpty) return entry;
    }
    return null;
  }

  // -- targets ----------------------------------------------------------------

  void _addTarget(_TargetEntry entry) {
    final tag = entry.tag;
    if (tag != null) _targets[tag] = entry;
  }

  void _removeTarget(_TargetEntry entry) {
    final tag = entry.tag;
    if (tag != null && identical(_targets[tag], entry)) _targets[tag] = null;
  }

  // -- staging ----------------------------------------------------------------

  /// Stages the tap's handoff for the next push. Replaces an unclaimed one
  /// (a second tap before the first push) and arms the drop timer.
  void _stage(_Handoff handoff) {
    _pendingTimer?.cancel();
    _pending = handoff;
    _pendingTimer = Timer(_kPendingTtl, () => _pending = null);
  }

  /// Consumes the staged handoff whose push just arrived.
  _Handoff? _takePending() {
    final pending = _pending;
    _pendingTimer?.cancel();
    _pendingTimer = null;
    _pending = null;
    return pending;
  }

  // -- flights ----------------------------------------------------------------

  /// Binds a staged handoff to the route its push created and lifts the
  /// ghost. Called by the observer's `didPush`; a route without a
  /// transition animation carries no flight.
  void beginPushFlight(Route<Object?> route) {
    if (route is! TransitionRoute) return;
    final animation = route.animation;
    if (animation == null) return;
    final handoff = _takePending();
    if (handoff == null) return;
    _startFlight(handoff: handoff, route: route, direction: _FlightDirection.push, animation: animation);
  }

  /// Spawns the reverse flight when a landed flight's page pops. A source
  /// that is gone (the card scrolled out of its grid) skips the ghost — the
  /// page transition alone still plays.
  void beginPopFlight(Route<Object?> route) {
    final landed = _routeFlights[route];
    if (landed == null || !landed.landed) return;
    if (route is! TransitionRoute) return;
    final animation = route.animation;
    if (animation == null) return;
    final source = _sourceForPop(landed);
    if (source == null) return;
    final sourceRect = _rectOf(source.key);
    final targetEntry = _targets[landed.handoff.tag];
    final targetRect = targetEntry == null ? null : _rectOf(targetEntry.key);
    if (sourceRect == null || targetRect == null || sourceRect.isEmpty) return;
    // The push flight is over; the pop flight takes the route's slot.
    _discardFlight(landed);
    final handoff = _Handoff(
      tag: landed.handoff.tag,
      image: landed.handoff.image,
      sourceRect: sourceRect,
      sourceRadius: landed.handoff.sourceRadius,
      source: source,
    );
    _startFlight(
      handoff: handoff,
      route: route,
      direction: _FlightDirection.pop,
      animation: animation,
      startRect: targetRect,
    );
  }

  /// A flight's route left the navigator without popping (replaced,
  /// removed): the ghost comes down with it.
  void discardFlights(Route<Object?> route) => _discardFlight(_routeFlights[route]);

  void _discardFlight(_Flight? flight) {
    if (flight == null) return;
    if (!identical(_routeFlights[flight.route], flight)) return;
    _routeFlights.remove(flight.route);
    flight
      ..unbind()
      .._takeGhostDown();
    progressFor(flight.handoff.tag).value = 1;
  }

  void _endFlight(_Flight flight) {
    progressFor(flight.handoff.tag).value = 1;
    if (identical(_routeFlights[flight.route], flight)) _routeFlights.remove(flight.route);
  }

  void reportProgress(String tag, double value) => progressFor(tag).value = value;

  void _startFlight({
    required _Handoff handoff,
    required Route<Object?> route,
    required _FlightDirection direction,
    required Animation<double> animation,
    Rect? startRect,
  }) {
    final overlay = route.navigator?.overlay;
    if (overlay == null) return;
    final flight = _Flight(handoff: handoff, route: route, direction: direction, animation: animation);
    final entry = OverlayEntry(
      builder: (_) => _FlightGhost(coordinator: this, flight: flight, animation: animation, startRect: startRect),
    );
    flight.entry = entry;
    _routeFlights[route] = flight;
    flight.bind(this);
    overlay.insert(entry);
  }

  /// Cancels the pending drop timer; the per-window provider disposes this
  /// when the window closes.
  void dispose() {
    _pendingTimer?.cancel();
  }
}

/// The scope a flow's widgets read the window's coordinator through. It
/// sits above the navigator in the app's builder chain, so cards and detail
/// pages resolve the same object the window's observer serves.
class PlSharedElementScope extends StatelessWidget {
  /// Serves [coordinator] to [child]'s subtree.
  const PlSharedElementScope({required this.coordinator, required this.child, super.key});

  /// The window's flight bookkeeper.
  final PlFlightCoordinator coordinator;

  /// The subtree the scope covers.
  final Widget child;

  /// The coordinator above [context], or null where the app does not
  /// install flights (tests, a bare navigator).
  static PlFlightCoordinator? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PlSharedElementScopeData>()?.coordinator;

  @override
  Widget build(BuildContext context) => _PlSharedElementScopeData(coordinator: coordinator, child: child);
}

final class _PlSharedElementScopeData extends InheritedWidget {
  const _PlSharedElementScopeData({required this.coordinator, required super.child});

  final PlFlightCoordinator coordinator;

  @override
  bool updateShouldNotify(_PlSharedElementScopeData old) => !identical(old.coordinator, coordinator);
}

/// A card's cover, named for the flight. Registering is all it does — the
/// child draws exactly as it would unwrapped.
final class PlSharedElementSource extends StatefulWidget {
  /// Names [child] under [tag] with [image] as the ghost's picture.
  const PlSharedElementSource({required this.tag, required this.image, required this.child, super.key});

  /// The cover's identity, shared with the detail page's target — the room
  /// or season key the flow agrees on.
  final String tag;

  /// The picture the ghost draws; already cached (the card shows it).
  final ImageProvider<Object> image;

  /// The cover itself.
  final Widget child;

  @override
  State<PlSharedElementSource> createState() => _PlSharedElementSourceState();
}

class _PlSharedElementSourceState extends State<PlSharedElementSource> {
  final GlobalKey coverKey = GlobalKey();

  PlFlightCoordinator? _coordinator;
  _SourceEntry? _entry;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final coordinator = PlSharedElementScope.maybeOf(context);
    if (identical(_coordinator, coordinator)) return;
    _unregister();
    _coordinator = coordinator;
    if (coordinator != null) {
      _entry = _SourceEntry(this);
      coordinator._addSource(widget.tag, _entry!);
    }
  }

  @override
  void didUpdateWidget(PlSharedElementSource oldWidget) {
    super.didUpdateWidget(oldWidget);
    final entry = _entry;
    if (oldWidget.tag != widget.tag && entry != null) {
      // The image reads live, so only the name moves.
      _coordinator?._removeSource(oldWidget.tag, entry);
      _coordinator?._addSource(widget.tag, entry);
    }
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  void _unregister() {
    final entry = _entry;
    if (entry != null) _coordinator?._removeSource(widget.tag, entry);
    _entry = null;
    _coordinator = null;
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(key: coverKey, child: widget.child);
}

/// The detail page's landing slot. With [reveal] the slot stays hidden
/// while a flight for its tag is in the air and tone-fades in as the ghost
/// hands over; without it the slot draws normally and only its rect is
/// used (a live picture cannot be hidden for a landing).
final class PlSharedElementTarget extends StatefulWidget {
  /// Names [child] under [tag]; [radius] is the corner the ghost lands
  /// with (the slot's own theme card radius by default).
  ///
  /// A null [tag] registers nothing: the slot only exists once the page
  /// knows what it is showing (a room still loading its detail), and until
  /// then a ghost simply has no landing to measure.
  const PlSharedElementTarget({required this.tag, required this.child, this.reveal = false, this.radius, super.key});

  /// The identity shared with the card's source.
  final String? tag;

  /// The landing slot's content.
  final Widget child;

  /// Whether the slot hides until the ghost hands over.
  final bool reveal;

  /// The landing corner; null resolves the theme's card radius.
  final BorderRadius? radius;

  @override
  State<PlSharedElementTarget> createState() => _PlSharedElementTargetState();
}

class _PlSharedElementTargetState extends State<PlSharedElementTarget> {
  // The answer a target reads when no flight ever flew for its tag.
  static final ValueNotifier<double> _settled = ValueNotifier<double>(1);

  final GlobalKey slotKey = GlobalKey();

  PlFlightCoordinator? _coordinator;
  _TargetEntry? _entry;
  ValueListenable<double> _progress = _settled;

  bool get _registers => widget.tag != null && _coordinator != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final coordinator = PlSharedElementScope.maybeOf(context);
    if (!identical(_coordinator, coordinator)) {
      final entry = _entry;
      if (entry != null) _coordinator?._removeTarget(entry);
      _coordinator = coordinator;
      _entry = coordinator == null ? null : _TargetEntry(this);
      if (_entry != null) coordinator!._addTarget(_entry!);
    }
    _progress = _registers ? coordinator!.progressFor(widget.tag!) : _settled;
  }

  @override
  void didUpdateWidget(PlSharedElementTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tag != widget.tag) {
      final entry = _entry;
      if (entry != null) {
        _coordinator?._removeTarget(entry);
        if (widget.tag != null) _coordinator?._addTarget(entry);
      }
      _progress = _registers ? _coordinator!.progressFor(widget.tag!) : _settled;
    }
  }

  @override
  void dispose() {
    final entry = _entry;
    if (entry != null) _coordinator?._removeTarget(entry);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = KeyedSubtree(key: slotKey, child: widget.child);
    if (!widget.reveal) return child;
    return ValueListenableBuilder<double>(
      valueListenable: _progress,
      builder: (context, progress, child) {
        final motion = PlMotion.of(context);
        return AnimatedOpacity(
          opacity: progress >= _kHandoverAt ? 1 : 0,
          duration: motion.tone,
          curve: motion.toneCurve,
          child: child,
        );
      },
      child: child,
    );
  }
}

/// Stages the tap's flight: the cover under [tag] inside [context]'s own
/// subtree is snapshotted and handed to the next push. Call it from the
/// card's own build context, immediately before the push itself — the two
/// run in one callback, the same tap.
///
/// Silent no-ops keep the call sites dumb: no flights in this app (no
/// scope), reduce motion, TV, no matching cover, no cover on screen — the
/// push then plays its plain page transition.
void capturePlFlight(BuildContext context, {required String tag}) {
  final coordinator = PlSharedElementScope.maybeOf(context);
  if (coordinator == null) return;
  // TV and reduce-motion strip movement from the page transitions; a ghost
  // flying over a fade-only arrival would reintroduce it.
  final motion = DsTheme.motionOf(context);
  if (motion.reduced || Env.isTv) return;
  final source = coordinator._sourceUnder(tag, context as Element);
  if (source == null) return;
  final rect = _rectOf(source.key);
  if (rect == null || rect.isEmpty) return;
  coordinator._stage(
    _Handoff(
      tag: tag,
      image: source.image,
      sourceRect: rect,
      sourceRadius: BorderRadius.circular(DsTheme.of(context).radii.card),
      source: source,
    ),
  );
}

/// The observer a window's router installs beside its route observer: it
/// binds staged handoffs to pushed routes, spawns reverse flights on pops,
/// and brings ghosts down when a flight's route leaves the navigator any
/// other way.
final class PlFlightObserver extends NavigatorObserver {
  /// Serves [coordinator] — the window's own.
  PlFlightObserver(this.coordinator);

  final PlFlightCoordinator coordinator;

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) {
    coordinator.beginPushFlight(route);
  }

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) {
    coordinator.beginPopFlight(route);
  }

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) {
    coordinator.discardFlights(route);
  }

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    if (oldRoute != null) coordinator.discardFlights(oldRoute);
  }
}

/// The ghost: an already-cached image drawn in the root overlay at a rect
/// that chases the two live ends of the flight — the card's cover on one
/// side, the landing slot on the other — on the route's own movement
/// curve. Both ends are re-read every frame, so the shell's parallax shift
/// and the page's own arrival landings are followed, and a cover whose
/// card scrolled away mid-flight falls back to the rect it was staged with.
final class _FlightGhost extends StatelessWidget {
  const _FlightGhost({
    required this.coordinator,
    required this.flight,
    required this.animation,
    required this.startRect,
  });

  final PlFlightCoordinator coordinator;
  final _Flight flight;
  final Animation<double> animation;

  /// A pop flight's fixed end: the landing slot's rect, captured when the
  /// pop began (the slot is unmounting; its key will not stay usable).
  final Rect? startRect;

  @override
  Widget build(BuildContext context) {
    final motion = PlMotion.of(context);
    final handoff = flight.handoff;
    final push = flight.direction == _FlightDirection.push;
    final target = coordinator._targets[handoff.tag];
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final raw = animation.value.clamp(0.0, 1.0);
        // The push travels on the move spring, exactly as the page does;
        // the pop accelerates away the way the exits do.
        final t = (push ? motion.moveCurve.transform(raw) : PlCurves.accelerate.transform(1 - raw)).clamp(0.0, 1.0);
        final sourceRect = _rectOf(handoff.source.key) ?? handoff.sourceRect;
        final landingRect = push ? (target == null ? null : _rectOf(target.key)) : startRect;
        final from = push ? sourceRect : (landingRect ?? handoff.sourceRect);
        final to = push ? (landingRect ?? handoff.sourceRect) : sourceRect;
        final rect = Rect.lerp(from, to, t)!;
        final radius = BorderRadius.lerp(handoff.sourceRadius, target?.radius ?? handoff.sourceRadius, t)!;
        final opacity = push
            ? (t <= _kHandoverAt ? 1.0 : 1 - PlCurves.standard.transform((t - _kHandoverAt) / (1 - _kHandoverAt)))
            : (t <= 0.75 ? 1.0 : 1 - PlCurves.standard.transform((t - 0.75) / 0.25));
        return Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: ClipRRect(
                borderRadius: radius,
                child: RepaintBoundary(child: child),
              ),
            ),
          ),
        );
      },
      child: Image(image: handoff.image, fit: BoxFit.cover),
    );
  }
}
