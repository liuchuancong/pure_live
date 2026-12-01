import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/shared/shared.dart' show NavigationItem, showActionsPanel;

/// One page instance's narrow-mode verbs, registered under a lifecycle key.
typedef PageHeadActions = ({NavigationItem owner, List<Widget> actions, bool active, int revision});

final class PageHeadActionsController extends Notifier<Map<Object, PageHeadActions>> {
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

final pageHeadActionsProvider = NotifierProvider<PageHeadActionsController, Map<Object, PageHeadActions>>(
  PageHeadActionsController.new,
);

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
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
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
      if (!mounted || generation != _generation || !_container.exists(pageHeadActionsProvider)) return;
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!container.exists(pageHeadActionsProvider)) return;
      container.read(pageHeadActionsProvider.notifier).unregister(_registration);
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The shell's two direct verbs and one labelled overflow panel.
final class PageHeadActionsOverflow extends StatelessWidget {
  const PageHeadActionsOverflow({required this.actions, this.maxDirect = 2, super.key});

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
          DsButton(
            variant: DsButtonVariant.secondary,
            size: DsSize.sm,
            semanticLabel: t.common.more,
            leading: const DsIcon(DsIcons.chevronDown, size: 14),
            child: Text(t.common.more),
            onPressed: () => unawaited(
              showActionsPanel(
                context,
                title: t.common.more,
                children: [for (final action in overflow) _OverflowAction(child: action)],
              ),
            ),
          ),
      ],
    );
  }
}

final class _OverflowAction extends StatelessWidget {
  const _OverflowAction({required this.child});

  final Widget child;

  bool get _enabled => child is! DsButton || (child as DsButton).onPressed != null;

  void _dismiss(BuildContext context) {
    if (!_enabled) return;
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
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
      onPointerUp: (_) => _dismiss(context),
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
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
