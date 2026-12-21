import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem;
import 'package:pure_live/shared/widgets/app_panel.dart' show AppPanel, showAppPanel;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'page_head_actions.g.dart';

/// One page instance's narrow-mode verbs, registered under a lifecycle key.
typedef PageHeadActions = ({NavigationItem owner, List<Widget> actions, bool active, int revision});

@Riverpod(keepAlive: true, name: 'pageHeadActionsProvider')

final class PageHeadActionsController extends _$PageHeadActionsController {
  int _revision = 0;

  @override
  Map<Object, PageHeadActions> build() => const {};

  void register(Object key, PageHeadActions actions) => state = {...state, key: actions};

  void unregister(Object key) {
    if (!state.containsKey(key)) return;
    state = {...state}..remove(key);
  }

  List<Widget> actionsFor(NavigationItem owner) {
    PageHeadActions? selected;
    for (final actions in state.values) {
      if (actions.owner != owner || !actions.active) continue;
      if (selected == null || actions.revision > selected.revision) selected = actions;
    }
    return selected?.actions ?? const [];
  }

  int nextRevision() => ++_revision;
}

/// Keeps a page's head verbs tied to that page instance's lifetime.
final class PageHeadActionsScope extends StatefulWidget {
  const PageHeadActionsScope({
    required this.owner,
    required this.actions,
    required this.child,
    this.active = true,
    super.key,
  });

  final NavigationItem owner;
  final List<Widget> actions;
  final bool active;
  final Widget child;

  @override
  State<PageHeadActionsScope> createState() => _PageHeadActionsScopeState();
}

final class _PageHeadActionsScopeState extends State<PageHeadActionsScope> {
  final Object _registration = Object();
  late final ProviderContainer _container;

  /// Open while the container lives: the scope's container goes with its
  /// window, and a withdrawal a disposal scheduled finds nothing left to
  /// withdraw once this has been closed with it.
  late final ProviderSubscription<Map<Object, PageHeadActions>> _liveness;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _liveness = _container.listen(pageHeadActionsProvider, (_, _) {});
    _schedulePublish();
  }

  @override
  void didUpdateWidget(PageHeadActionsScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.owner != widget.owner ||
        oldWidget.active != widget.active ||
        !listEquals(oldWidget.actions, widget.actions)) {
      _schedulePublish();
    }
  }

  void _schedulePublish() {
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || generation != _generation || !_container.read(pageHeadActionsProvider.exists)) return;
      final controller = _container.read(pageHeadActionsProvider.notifier);
      controller.register(_registration, (
        owner: widget.owner,
        actions: widget.actions,
        active: widget.active,
        revision: controller.nextRevision(),
      ));
    });
  }

  @override
  void dispose() {
    _generation++;
    final container = _container;
    final liveness = _liveness;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A window that closed took its container with it before this frame:
      // the registration went with the scope, and there is nothing left to
      // withdraw.
      if (liveness.closed) return;
      liveness.close();
      if (!container.read(pageHeadActionsProvider.exists)) return;
      container.read(pageHeadActionsProvider.notifier).unregister(_registration);
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One narrow-head verb. The head wears it as a square; the menu shows it as
/// a row of its words. Pages hand these up instead of button widgets, so one
/// verb renders right in either place.
final class HeadVerb extends StatelessWidget {
  const HeadVerb({required this.icon, required this.label, this.onPressed, super.key});

  /// The verb's mark, in the head and on its menu row.
  final DsIconData icon;

  /// The verb's words: the square's tooltip and the menu row's title.
  final String label;

  /// What pressing it does.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DsTooltip(
      excludeFromSemantics: true,
      message: label,
      child: DsButton.icon(
        variant: DsButtonVariant.secondary,
        size: DsSize.sm,
        semanticLabel: label,
        onPressed: onPressed,
        icon: DsIcon(icon, size: 16),
      ),
    );
  }
}

/// The head's one direct verb and the rest in a menu: the ⋮ opens a panel
/// whose rows are the verbs' icons and words — a menu, not a sheet of
/// stretched buttons.
final class PageHeadActionsOverflow extends StatelessWidget {
  const PageHeadActionsOverflow({required this.actions, this.maxDirect = 1, super.key});

  final List<Widget> actions;
  final int maxDirect;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final direct = actions.take(maxDirect).toList();
    final overflow = actions.skip(maxDirect).toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: DsSpace.s8,
      children: [
        if (direct.isNotEmpty)
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(mainAxisSize: MainAxisSize.min, spacing: DsSpace.s8, children: direct),
            ),
          ),
        if (overflow.isNotEmpty)
          DsTooltip(
            excludeFromSemantics: true,
            message: t.common.more,
            child: DsButton.icon(
              variant: DsButtonVariant.secondary,
              size: DsSize.sm,
              semanticLabel: t.common.more,
              onPressed: () => unawaited(
                showAppPanel<void>(
                  context: context,
                  builder: (_) => AppPanel(
                    // No words in the header — the rows name themselves, and the
                    // close button is the only chrome — the way the reference's
                    // panel wears none. The sheet hugs its rows instead of holding
                    // a page-height floor: a two-row menu floored at the panel's
                    // old minimum was a white slab with the rows marooned at its
                    // top.
                    title: const SizedBox.shrink(),
                    semanticLabel: t.common.more,
                    minChildHeight: 0,
                    child: DsListSection(
                      // The panel is the surface already: the section keeps the
                      // rows and their hairline, not a second card with its own
                      // fill, shadows and inset under the same two words.
                      style: const DsListSectionStyle(
                        background: Color(0x00000000),
                        shadows: [],
                        padding: EdgeInsets.zero,
                        dividerEndIndent: DsSpace.s12,
                      ),
                      children: [
                        for (final action in overflow)
                          if (action is HeadVerb)
                            DsListRow(
                              leading: DsIcon(action.icon),
                              title: Text(action.label),
                              onPressed: action.onPressed == null
                                  ? null
                                  : () {
                                      // The panel rides the root navigator; the
                                      // page-side context sits in a shell branch,
                                      // whose stack has nothing to pop.
                                      Navigator.of(context, rootNavigator: true).pop();
                                      action.onPressed!();
                                    },
                            )
                          else
                            _OverflowAction(child: action),
                      ],
                    ),
                  ),
                ),
              ),
              icon: const DsIcon(DsIcons.moreVert, size: 16),
            ),
          ),
      ],
    );
  }
}

final class _OverflowAction extends StatefulWidget {
  const _OverflowAction({required this.child});

  final Widget child;

  @override
  State<_OverflowAction> createState() => _OverflowActionState();
}

final class _OverflowActionState extends State<_OverflowAction> {
  /// Where the current press started; null between presses.
  Offset? _pressOrigin;

  bool get _enabled => widget.child is! DsButton || (widget.child as DsButton).onPressed != null;

  void _dismiss(BuildContext context) {
    if (!_enabled) return;
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route?.isActive != true) return;
      if (route!.isCurrent) {
        navigator.pop();
      } else {
        navigator.removeRoute(route);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => _pressOrigin = event.localPosition,
      onPointerUp: (event) {
        final origin = _pressOrigin;
        _pressOrigin = null;
        // A drag that ends over the row is the panel scrolling, not a pick:
        // only a pointer that stayed within the tap slop closes the panel,
        // so a scroll through the rows leaves it open.
        if (origin != null && (event.localPosition - origin).distance <= kTouchSlop) {
          _dismiss(context);
        }
      },
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          final enter = event.logicalKey == LogicalKeyboardKey.enter;
          final space = event.logicalKey == LogicalKeyboardKey.space;
          if ((event is KeyDownEvent && enter) || (event is KeyUpEvent && (enter || space))) {
            _dismiss(context);
          }
          return KeyEventResult.ignored;
        },
        child: SizedBox(width: double.infinity, child: widget.child),
      ),
    );
  }
}
