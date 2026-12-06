import 'dart:async' show Timer;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';

import 'package:pure_live/shared/focus/tv_dialog_lock.dart';

/// Opens a dialog on a TV surface: the dialog owns the remote while it is up
/// ([tvDialogLock], so a card's select cannot fire through it), its focus
/// never escapes to the covered page ([TvDialogFocusGuard]), and the item
/// the viewer acted on gets the keyboard back after it closes.
///
/// The lock releases a beat after the dialog's future completes, because a
/// dialog's focus tree dies only when its exit transition ends — a select
/// landing in that window must still find the lock up.
/// The unlock scheduled when the last TV dialog closed; cancelled by the
/// next open so two dialogs closing in a row cannot free each other's
/// guard early.
Timer? _tvDialogUnlock;

/// How many `showTvDialog` futures are in flight. The lock is one boolean,
/// so a nested dialog's close must not free what the outer one still
/// holds: the beat only unlocks when this is back to zero.
int _tvDialogsOpen = 0;

Future<T?> showTvDialog<T>({required BuildContext context, required WidgetBuilder builder, bool dismissible = true}) {
  final invoking = FocusManager.instance.primaryFocus;
  return _tvSurfaced<T>(
    invoking,
    () => showDsDialog<T>(
      context: context,
      dismissible: dismissible,
      builder: (context) => TvDialogFocusGuard(child: builder(context)),
    ),
  );
}

/// Opens a panel on a TV surface. A panel is bare content until a panel
/// frame surfaces it — routed through the dialog opener it would draw its
/// rows straight onto the dimmed page with no surface, no bounds and a
/// close button pinned to the screen's corner — so the panel goes through
/// [showDsPanel], keeping the same remote lock, focus guard and focus
/// hand-back as a TV dialog.
Future<T?> showTvPanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
  DsPanelPresentation presentation = DsPanelPresentation.auto,
}) {
  final invoking = FocusManager.instance.primaryFocus;
  return _tvSurfaced<T>(
    invoking,
    () => showDsPanel<T>(
      context: context,
      presentation: presentation,
      dismissible: dismissible,
      builder: (context) => TvDialogFocusGuard(child: builder(context)),
    ),
  );
}

/// The shared TV surfacing: the remote lock, the counted open, the deferred
/// unlock and the focus hand-back, one body behind the dialog and panel
/// openers — a confirm closing inside a panel must not free the remote
/// while the panel still holds it.
Future<T?> _tvSurfaced<T>(FocusNode? invoking, Future<T?> Function() open) async {
  // The one deferred unlock: a dialog opened inside the last one's
  // window cancels it, so a stale timer never frees the lock early.
  _tvDialogUnlock?.cancel();
  tvDialogLock.lock();
  _tvDialogsOpen++;
  try {
    return await open();
  } finally {
    _tvDialogsOpen--;
    _tvDialogUnlock = Timer(const Duration(milliseconds: 350), () {
      // A confirm opened inside a panel closes first, and its beat runs
      // out while the panel is still up; only the last close frees the
      // remote.
      if (_tvDialogsOpen == 0) tvDialogLock.unlock();
    });
    _restoreInvokingFocus(invoking);
  }
}

/// Hands the keyboard back to the item that opened the dialog, and keeps
/// asserting it until the exit transition has finished killing the dialog's
/// own focus tree — long enough to outlast the dpad root's fallback, short
/// enough never to fight the viewer.
void _restoreInvokingFocus(FocusNode? node) {
  if (node == null) return;
  final deadline = DateTime.now().add(const Duration(milliseconds: 900));
  void attempt() {
    if (FocusManager.instance.primaryFocus == node) return; // Settled.
    if (DateTime.now().isAfter(deadline)) return;
    // A dialog opened inside this window holds the keyboard through its own
    // guard on purpose; asserting the invoking node from here would fight
    // that guard frame for frame until the deadline. Stand down while the
    // focus sits on another route, and resume once it comes back.
    if (_heldByAnotherRoute(node)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => attempt());
      return;
    }
    final usable = node.parent != null && node.context?.mounted == true && node.canRequestFocus;
    if (usable) node.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) => attempt());
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => attempt());
}

/// Whether the focus is currently held by a route other than [node]'s — a
/// dialog opened over the page the invoking node lives on. `null` or a bare
/// scope (a focus crossing scopes mid-traversal) waits like the guard's own
/// frame of grace does.
bool _heldByAnotherRoute(FocusNode node) {
  final primary = FocusManager.instance.primaryFocus;
  if (primary == null || primary is FocusScopeNode) return false;
  final primaryContext = primary.context;
  final nodeContext = node.context;
  if (primaryContext == null || nodeContext == null) return false;
  final primaryRoute = ModalRoute.of(primaryContext);
  final nodeRoute = ModalRoute.of(nodeContext);
  return primaryRoute != null && !identical(primaryRoute, nodeRoute);
}

/// Keeps the focus inside the dialog it wraps.
///
/// The dpad root's own fallback answers a focus death by taking the
/// top-most focusable it can find — and a dialog's focus tree disposes only
/// when its exit transition ends, while the responsive list behind the
/// dialog rebuilds right away. Left alone, the highlight ends up on a card
/// underneath the visible dialog. The guard re-claims instead: whatever
/// held focus inside stays the target, and the first focusable inside is
/// the opening claim.
final class TvDialogFocusGuard extends StatefulWidget {
  /// Guards [child]'s focus.
  const TvDialogFocusGuard({required this.child, super.key});

  /// The dialog's content.
  final Widget child;

  @override
  State<TvDialogFocusGuard> createState() => _TvDialogFocusGuardState();
}

final class _TvDialogFocusGuardState extends State<TvDialogFocusGuard> {
  /// How many frames the opening claim may keep retrying while the dialog's
  /// rows are still building.
  static const int _maxClaimAttempts = 10;

  late final FocusNode _root = FocusNode(canRequestFocus: false, skipTraversal: true, debugLabel: 'tv dialog guard');
  FocusNode? _lastInside;
  bool _scheduled = false;
  int _claimAttempts = 0;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) => _claim());
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChange);
    _root.dispose();
    super.dispose();
  }

  /// Records where the viewer was while the dialog holds the keyboard, and
  /// answers a focus death one frame later: the focus that moved inside is
  /// left alone; the focus that died or escaped pulls the last known
  /// in-dialog node back. The frame of grace keeps a focus that is crossing
  /// a scope boundary (reported as a bare FocusScopeNode for an instant)
  /// from being read as an escape.
  void _onFocusChange() {
    if (!mounted || _scheduled) return;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary is! FocusScopeNode && _inside(primary)) {
      _lastInside = primary;
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null || !route.isCurrent) return;
      final settled = FocusManager.instance.primaryFocus;
      if (settled != null && settled is! FocusScopeNode && _inside(settled)) return;
      final last = _lastInside;
      final target = last != null && _usable(last) ? last : _firstFocusableInside();
      if (target != null) target.requestFocus();
    });
  }

  /// The opening claim: the first focusable inside, retried while the
  /// dialog's rows build. A dialog whose own action button autofocuses
  /// settles before this ever needs to move anything.
  void _claim() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    final primary = FocusManager.instance.primaryFocus;
    if (primary != null && primary is! FocusScopeNode && _inside(primary)) return;
    final first = _firstFocusableInside();
    if (first != null) {
      first.requestFocus();
      return;
    }
    if (_claimAttempts < _maxClaimAttempts) {
      _claimAttempts++;
      WidgetsBinding.instance.addPostFrameCallback((_) => _claim());
    }
  }

  bool _inside(FocusNode node) {
    final nodeContext = node.context;
    if (nodeContext == null || !nodeContext.mounted) return false;
    var inside = false;
    nodeContext.visitAncestorElements((element) {
      if (element == context) {
        inside = true;
        return false;
      }
      return true;
    });
    return inside;
  }

  static bool _usable(FocusNode node) => node.parent != null && node.context?.mounted == true && node.canRequestFocus;

  /// The tree's first focusable below the guard, in build order.
  FocusNode? _firstFocusableInside() {
    for (final node in _root.descendants) {
      if (_usable(node)) return node;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _root, canRequestFocus: false, skipTraversal: true, child: widget.child);
}
