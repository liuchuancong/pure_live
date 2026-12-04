import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/app/providers/providers.dart';
import 'package:pure_live/app/windows/context/app_window_context.dart' show appWindowContextProvider;
import 'package:pure_live/shared/enums/app_module.dart';

final class TrayPlaybackBinding extends ConsumerStatefulWidget {
  const TrayPlaybackBinding({
    required this.sessionId,
    required this.module,
    required this.snapshot,
    required this.execute,
    required this.child,
    super.key,
  });

  final String sessionId;
  final AppModule module;
  final TrayPlaybackSnapshot? Function(WidgetRef ref) snapshot;
  final TrayPlaybackExecutor execute;
  final Widget child;

  @override
  ConsumerState<TrayPlaybackBinding> createState() => _TrayPlaybackBindingState();
}

final class _TrayPlaybackBindingState extends ConsumerState<TrayPlaybackBinding> {
  late final TrayPlaybackRegistry _registry = ref.read(trayPlaybackRegistryProvider.notifier);

  /// The view this binding publishes under, or null where the form factor
  /// has no window at all (a phone, a TV): there is no tray to publish to,
  /// and the read would throw, so the whole binding stands down.
  int? get _viewId {
    try {
      return ref.read(appWindowContextProvider).viewId;
    } on Object {
      return null;
    }
  }

  String? _id;
  AppModule? _module;
  TrayPlaybackExecutor? _executor;
  TrayPlaybackSnapshot? _published;

  @override
  void dispose() {
    final id = _id;
    if (id != null) {
      scheduleMicrotask(() => _registry.unregister(id));
    }
    super.dispose();
  }

  void _publish(TrayPlaybackSnapshot? next) {
    final viewId = _viewId;
    if (viewId == null) return;
    final id = '$viewId:${widget.sessionId}';
    if (_id != id) {
      final previous = _id;
      if (previous != null) _registry.unregister(previous);
      _id = id;
      _published = null;
      _executor = null;
      _module = null;
    }
    if (next == null) {
      _published = null;
      _registry.unregister(id);
      return;
    }
    if (_published == next && _executor == widget.execute && _module == widget.module) return;
    _published = next;
    _executor = widget.execute;
    _module = widget.module;
    _registry.register(id: id, viewId: viewId, module: widget.module, snapshot: next, execute: widget.execute);
  }

  @override
  Widget build(BuildContext context) {
    final next = widget.snapshot(ref);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _publish(next);
    });
    return widget.child;
  }
}
