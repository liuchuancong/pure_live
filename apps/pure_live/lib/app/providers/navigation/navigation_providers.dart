import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/providers/window/window_providers.dart' show windowIdProvider;
import 'package:pure_live/shared/shared.dart';

/// The destination the shell currently shows. Riverpod mounts one controller
/// per window because the provider depends on that window's identity.
final class SelectedNavItemController extends Notifier<NavigationItem> {
  @override
  NavigationItem build() => NavigationItem.hot;

  /// The destination the shell is showing.
  NavigationItem get selected => state;

  /// Moves the selection; the layouts read this for their bars and rails.
  set selected(NavigationItem item) => state = item;
}

/// The selected navigation destination.
final selectedNavItemProvider = NotifierProvider<SelectedNavItemController, NavigationItem>(
  SelectedNavItemController.new,
  dependencies: [windowIdProvider],
);
