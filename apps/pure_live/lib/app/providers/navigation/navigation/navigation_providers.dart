import 'package:pure_live/app/providers/window/registry/window_providers.dart' show windowId, windowIdProvider;
import 'package:pure_live/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'navigation_providers.g.dart';

/// The destination the shell currently shows. Riverpod mounts one controller
/// per window because the provider depends on that window's identity.
@Riverpod(keepAlive: true, name: 'selectedNavItemProvider', dependencies: [windowId])


final class SelectedNavItemController extends _$SelectedNavItemController {
  @override
  NavigationItem build() => NavigationItem.hot;

  /// Moves the selection; the layouts read this for their bars and rails.
  // ignore: use_setters_to_change_properties
  void select(NavigationItem item) => state = item;
}
