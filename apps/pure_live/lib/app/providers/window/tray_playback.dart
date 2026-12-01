import 'dart:async';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pure_live/shared/enums/app_module.dart';

enum TrayPlaybackAction {
  show,
  togglePlay,
  mute,
  screenshot,
  previous,
  next,
  previousPart,
  nextPart,
  previousEpisode,
  nextEpisode,
  rewind,
  forward,
  openQueue,
  openGuide,
  openChat,
  startRecording,
  stopRecording,
  close,
}

@immutable
final class TrayPlaybackSnapshot {
  TrayPlaybackSnapshot({
    required this.title,
    required this.playing,
    required this.muted,
    Set<TrayPlaybackAction> actions = const {},
    Set<TrayPlaybackAction> disabled = const {},
  }) : actions = Set.unmodifiable(actions),
       disabled = Set.unmodifiable(disabled);

  final String title;
  final bool playing;
  final bool muted;
  final Set<TrayPlaybackAction> actions;
  final Set<TrayPlaybackAction> disabled;

  TrayPlaybackSnapshot copyWith({
    String? title,
    bool? playing,
    bool? muted,
    Set<TrayPlaybackAction>? actions,
    Set<TrayPlaybackAction>? disabled,
  }) => TrayPlaybackSnapshot(
    title: title ?? this.title,
    playing: playing ?? this.playing,
    muted: muted ?? this.muted,
    actions: actions ?? this.actions,
    disabled: disabled ?? this.disabled,
  );

  @override
  bool operator ==(Object other) =>
      other is TrayPlaybackSnapshot &&
      other.title == title &&
      other.playing == playing &&
      other.muted == muted &&
      other.actions.length == actions.length &&
      other.actions.containsAll(actions) &&
      other.disabled.length == disabled.length &&
      other.disabled.containsAll(disabled);

  @override
  int get hashCode =>
      Object.hash(title, playing, muted, Object.hashAllUnordered(actions), Object.hashAllUnordered(disabled));
}

final class TrayPlaybackSession {
  const TrayPlaybackSession({required this.id, required this.viewId, required this.module, required this.snapshot});

  final String id;
  final int viewId;
  final AppModule module;
  final TrayPlaybackSnapshot snapshot;
}

typedef TrayPlaybackExecutor = FutureOr<void> Function(TrayPlaybackAction action);

final class TrayPlaybackRegistry extends Notifier<List<TrayPlaybackSession>> {
  final Map<String, TrayPlaybackExecutor> _executors = {};
  final Map<String, int> _order = {};
  var _sequence = 0;

  @override
  List<TrayPlaybackSession> build() => const [];

  void register({
    required String id,
    required int viewId,
    required AppModule module,
    required TrayPlaybackSnapshot snapshot,
    required TrayPlaybackExecutor execute,
  }) {
    _executors[id] = execute;
    _order.putIfAbsent(id, () => _sequence++);
    _publish(
      [
        ...state.where((session) => session.id != id),
        TrayPlaybackSession(id: id, viewId: viewId, module: module, snapshot: snapshot),
      ]..sort((a, b) => _order[a.id]!.compareTo(_order[b.id]!)),
    );
  }

  void update(String id, TrayPlaybackSnapshot snapshot) {
    final current = state.where((session) => session.id == id).firstOrNull;
    if (current == null || current.snapshot == snapshot) return;
    _publish(
      [
        for (final session in state)
          if (session.id == id)
            TrayPlaybackSession(id: id, viewId: session.viewId, module: session.module, snapshot: snapshot)
          else
            session,
      ]..sort((a, b) => _order[a.id]!.compareTo(_order[b.id]!)),
    );
  }

  void unregister(String id) {
    if (!ref.mounted) return;
    _executors.remove(id);
    _order.remove(id);
    if (state.any((session) => session.id == id)) {
      _publish(state.where((session) => session.id != id).toList());
    }
  }

  void unregisterWindow(int viewId) {
    final ids = state.where((session) => session.viewId == viewId).map((session) => session.id).toSet();
    for (final id in ids) {
      _executors.remove(id);
      _order.remove(id);
    }
    if (ids.isNotEmpty) _publish(state.where((session) => session.viewId != viewId).toList());
  }

  Future<void> execute(String id, TrayPlaybackAction action) async {
    final executor = _executors[id];
    if (executor == null) return;
    await executor(action);
  }

  void _publish(List<TrayPlaybackSession> next) {
    state = List.unmodifiable(next);
  }
}

final trayPlaybackRegistryProvider = NotifierProvider<TrayPlaybackRegistry, List<TrayPlaybackSession>>(
  TrayPlaybackRegistry.new,
);
