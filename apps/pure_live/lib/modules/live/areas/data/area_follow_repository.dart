import 'dart:async' show StreamSubscription, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';

/// The areas the viewer follows, one entry per `platform:areaId`.
///
/// The entry stores the fields the card and the rooms page need — the
/// area's identity, names and icon — as the JSON of a hand-rolled map:
/// `LiveArea` itself has no `toJson`, and the follow outlives any one
/// adapter's exact model shape.
final class AreaFollowRepository {
  /// Serves the [store] (the `area_follows` namespace, its values the
  /// stored maps above).
  AreaFollowRepository(this.store);

  /// The follows store: identity key → the area's stored fields.
  final JsonStore store;

  /// One toggle per area at a time: the decision reads a snapshot that a
  /// clone window's IPC commit can lag behind, so two quick presses (the
  /// heart plus its menu, or a double tap) must queue — otherwise both
  /// read "unfollowed", both add, and the undo press loses its word.
  final Map<String, Future<bool>> _toggling = {};

  /// Emits after every committed change.
  Stream<void> watch() => store.watch();

  /// The followed areas, in storage order (insertion). A row whose fields
  /// carry the wrong types — a hand edit, a half-written import — is
  /// skipped, not fatal: one bad line must not blind the whole shelf, and
  /// a retry that reopens the same store would answer the same bad row
  /// forever (the store loader's skip-a-bad-line rule).
  List<LiveArea> list() {
    final areas = <LiveArea>[];
    for (final value in store.values) {
      if (value is! Map) continue;
      try {
        areas.add(_areaOf(Map<String, Object?>.from(value)));
      } on Object {
        // The row stays in the store; the shelf just cannot show it.
      }
    }
    return areas;
  }

  /// Whether the area behind [identityKey] is followed.
  bool contains(String identityKey) => store.contains(identityKey);

  /// Follows [area]; an existing entry for its identity is replaced whole.
  Future<void> add(LiveArea area) => store.put(area.identityKey, _mapOf(area));

  /// Unfollows the area behind [identityKey]; a never-followed area is a
  /// no-op.
  Future<void> remove(String identityKey) => store.delete(identityKey);

  /// Toggles [area]; answers whether it is followed afterwards.
  Future<bool> toggle(LiveArea area) async {
    // A press inside another toggle of the same area chains after it, then
    // decides on the settled state — each press keeps its meaning without
    // the snapshot race.
    final inFlight = _toggling[area.identityKey];
    if (inFlight != null) await inFlight;
    final task = _toggle(area);
    _toggling[area.identityKey] = task;
    try {
      return await task;
    } finally {
      if (identical(_toggling[area.identityKey], task)) unawaited(_toggling.remove(area.identityKey));
    }
  }

  Future<bool> _toggle(LiveArea area) async {
    if (contains(area.identityKey)) {
      await remove(area.identityKey);
      return false;
    }
    await add(area);
    return true;
  }

  LiveArea _areaOf(Map<String, Object?> json) {
    final area = LiveArea.normalized(
      platform: json['platform'] as String? ?? '',
      areaId: json['areaId'] as String? ?? '',
      areaName: json['areaName'] as String? ?? '',
      parentAreaName: json['parentAreaName'] as String?,
      iconUrl: json['iconUrl'] as String?,
    );
    // The other half of the hand edit and half-written import above: a row
    // missing an identity field raises no cast to catch, and normalizing
    // cannot conjure the name back — left alone it renders as an unnamed
    // card (its key just ':') that opens an empty rooms page. The list's
    // row-level skip turns this throw into the same "cannot show it"
    // answer a mistyped field already gets.
    if (area.platform.isEmpty || area.areaId.isEmpty || area.areaName.isEmpty) {
      throw ArgumentError.value(json, 'row', 'missing an identity field');
    }
    return area;
  }

  Map<String, Object?> _mapOf(LiveArea area) => {
    'platform': area.platform,
    'areaId': area.areaId,
    'areaName': area.areaName,
    if (area.parentAreaName != null) 'parentAreaName': area.parentAreaName,
    if (area.iconUrl != null) 'iconUrl': area.iconUrl,
  };
}

/// The area-follows repository (one namespace, one process).
final areaFollowRepositoryProvider = FutureProvider<AreaFollowRepository>((ref) async {
  final store = await StorageStores.instance.openStore('area_follows');
  return AreaFollowRepository(store);
});

/// What the followed-areas view holds: the followed areas, whether the
/// repository has answered yet, and what went wrong when it could not.
typedef FollowedAreasState = ({bool ready, List<LiveArea> areas, String? error});

/// Mirrors the area-follows repository into the widget tree, so a follow
/// made on the areas page or the rooms page lands everywhere at once.
final class FollowedAreasController extends Notifier<FollowedAreasState> {
  StreamSubscription<void>? _subscription;

  /// The repository the subscription listens to: a retry may open a new
  /// store, and the old stream must not keep writing over its mirror.
  AreaFollowRepository? _subscribed;

  @override
  FollowedAreasState build() {
    ref.onDispose(_cancelSubscription);
    // The build's return seeds the state; stream events refresh it later.
    // Loading keeps the page's skeleton, while every failure is ready with
    // words and a retry rather than an endless wait.
    FollowedAreasState initial = (ready: false, areas: const <LiveArea>[], error: null);
    switch (ref.watch(areaFollowRepositoryProvider)) {
      case AsyncData(:final value):
        if (!identical(_subscribed, value)) {
          _cancelSubscription();
          _subscribed = value;
          try {
            _subscription = value.watch().listen(
              (_) => _refresh(value),
              onError: (Object error, StackTrace _) {
                // The cancel of a retired store's stream is unawaited: its
                // last words can land after the new subscription exists —
                // the same identical rule _refresh keeps, so the old store's
                // failure must not fault the new mirror either.
                if (identical(value, _subscribed)) _fail(error);
              },
            );
          } on Object catch (error) {
            _cancelSubscription();
            initial = (ready: true, areas: const <LiveArea>[], error: error.toString());
            break;
          }
        }
        try {
          initial = (ready: true, areas: value.list(), error: null);
        } on Object catch (error) {
          initial = (ready: true, areas: const <LiveArea>[], error: error.toString());
        }
      case AsyncError(:final error):
        _cancelSubscription();
        initial = (ready: true, areas: const <LiveArea>[], error: error.toString());
      default:
        _cancelSubscription();
    }
    return initial;
  }

  void _cancelSubscription() {
    unawaited(_subscription?.cancel() ?? Future<void>.value());
    _subscription = null;
    _subscribed = null;
  }

  void _refresh(AreaFollowRepository repository) {
    // A store swap cancels the old stream without awaiting it, so its last
    // event can land after the new subscription exists: only the store this
    // state is subscribed to may write the mirror — a retired store's
    // in-flight event must not overwrite the new one's answer.
    if (!identical(repository, _subscribed)) return;
    if (!ref.mounted) return;
    try {
      state = (ready: true, areas: repository.list(), error: null);
    } on Object catch (error) {
      _fail(error);
    }
  }

  void _fail(Object error) {
    if (!ref.mounted) return;
    state = (ready: true, areas: state.areas, error: error.toString());
  }

  /// Unfollows the area behind [identityKey].
  ///
  /// A closed store throws (the heart rule): the callers' toasts are the
  /// press's only feedback, and a silent return pretends the press worked.
  Future<void> remove(String identityKey) async {
    final repository = ref.read(areaFollowRepositoryProvider).value;
    if (repository == null) throw StateError('follow store not open');
    await repository.remove(identityKey);
  }

  /// Follows [area], whole.
  ///
  /// The shelf's undo toast is the verb's caller: an undo after a re-follow
  /// made elsewhere lands the same entry again — [AreaFollowRepository.add]
  /// replaces whole, so nothing doubles. A closed store throws like
  /// [remove] does.
  Future<void> add(LiveArea area) async {
    final repository = ref.read(areaFollowRepositoryProvider).value;
    if (repository == null) throw StateError('follow store not open');
    await repository.add(area);
  }

  /// Follows the area when it is not, unfollows it when it is.
  Future<void> toggle(LiveArea area) async {
    final repository = ref.read(areaFollowRepositoryProvider).value;
    if (repository == null) throw StateError('follow store not open');
    await repository.toggle(area);
  }
}

/// The followed areas.
final followedAreasProvider = NotifierProvider<FollowedAreasController, FollowedAreasState>(
  FollowedAreasController.new,
);
