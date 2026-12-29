import 'dart:async' show Future, unawaited;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pure_live/app/navigation/module_navigation.dart';
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/routing/navigation/route_names.dart';
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'shell_navigation.g.dart';

/// Bridges in-place shell selection (owned by `AppLayout`'s destination
/// trail) to callers that hold a WidgetRef rather than `AppLayout`'s context
/// — pages, providers, deep-link handlers.
///
/// One per ProviderScope (per window): `AppLayout` attaches its own handler
/// while mounted and detaches on dispose. Callers that find no handler write
/// the module and nav-item providers directly, which a later `AppLayout`
/// reads at init.
final class ShellSelectionBridge {
  ShellItemSelector? _handler;

  /// Whether an AppLayout is currently attached.
  bool get isAttached => _handler != null;

  void attach(ShellItemSelector handler) {
    if (_handler != handler) _handler = handler;
  }

  void detach(ShellItemSelector handler) {
    if (_handler == handler) _handler = null;
  }

  void select(AppModule module, NavigationItem item) => _handler?.call(module, item);
}

/// Signature of a shell selection handler.
typedef ShellItemSelector = void Function(AppModule module, NavigationItem item);

/// The bridge, one per container (per window).
@Riverpod(keepAlive: true)
ShellSelectionBridge shellSelectionBridge(Ref ref) => ShellSelectionBridge();

/// The destination [module] should show, validated against its menu and
/// detached pages (settings always allowed).
NavigationItem resolveModuleNavItem(AppModule module, NavigationItem? requested) {
  final nav = navigationOf(module);
  final landing = nav.landing;
  if (requested == null) return landing;
  if (requested == NavigationItem.settings) return requested;
  final allowed = {for (final block in nav.menu) ...block, ...nav.detached};
  return allowed.contains(requested) ? requested : landing;
}

String _shellPathFor(AppModule module, NavigationItem item) {
  if (module != AppModule.live) return RouteNames.popular;
  return switch (item) {
    NavigationItem.hot => RouteNames.popular,
    NavigationItem.zones => RouteNames.zones,
    NavigationItem.live => RouteNames.live,
    NavigationItem.favorites => RouteNames.favorites,
    NavigationItem.history => RouteNames.history,
    NavigationItem.search => RouteNames.search,
    NavigationItem.multiview => RouteNames.multiview,
    NavigationItem.record => RouteNames.recorder,
    NavigationItem.toolbox => RouteNames.toolbox,
    NavigationItem.logs => RouteNames.logs,
    NavigationItem.settings => RouteNames.settings,
    _ => RouteNames.popular,
  };
}

/// Switches the shell to [module] (and [item] or its landing page), syncing
/// the destination trail and sidebar highlight, and brings the shell route
/// to the front when invoked from a pushed detail or search route.
///
/// Replaces bare `context.go('/popular')` (which only changed the URL while
/// leaving `selectedModuleProvider` behind) and cold-start `maybePop()` with
/// nothing beneath (a dead back button).
void openModuleLanding(BuildContext context, WidgetRef ref, {required AppModule module, NavigationItem? item}) {
  final target = resolveModuleNavItem(module, item);
  ref.read(selectedModuleProvider.notifier).select(module);
  ref.read(selectedNavItemProvider.notifier).select(target);
  ref.read(shellSelectionBridgeProvider).select(module, target);

  final router = GoRouter.maybeOf(context);
  if (router == null) return;
  final shellPath = _shellPathFor(module, target);
  if (router.routeInformationProvider.value.uri.path != shellPath) {
    router.go(shellPath);
  }
}

/// Pops modal routes (panels, dialogs, popup menus) above the page that
/// contains [context] and only then pushes [location] on the router.
///
/// Pushing `context.push` straight out of an imperative `DsModalRoute` mixes
/// an imperative modal stack with go_router's declarative pages: the new page
/// lands *under* the still-closing sheet, or pops back into a reappearing
/// panel. Waiting on the routes' `popped` futures keeps the stacks clean.
void pushFromOverlay(BuildContext context, String location, {Object? extra, bool replace = false}) {
  final router = GoRouter.of(context);
  final navigator = Navigator.of(context, rootNavigator: true);
  final poppedFutures = <Future<Object?>>[];
  navigator.popUntil((route) {
    if (route is PageRoute) return true;
    if (route is ModalRoute) poppedFutures.add(route.popped);
    return false;
  });
  var done = false;
  void push() {
    if (done) return;
    done = true;
    if (replace) {
      unawaited(router.pushReplacement(location, extra: extra));
    } else {
      unawaited(router.push(location, extra: extra));
    }
  }

  if (poppedFutures.isEmpty) {
    push();
  } else {
    unawaited(Future.wait(poppedFutures).then<void>((_) => push()));
  }
}

/// The bottom of every page's back ladder: pop when there is a page below on
/// the root navigator, otherwise land on [fallbackModule]'s own landing page.
void popPageOrOpenModule(
  BuildContext context,
  WidgetRef ref, {
  required AppModule fallbackModule,
  NavigationItem? fallbackItem,
}) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  openModuleLanding(context, ref, module: fallbackModule, item: fallbackItem);
}
