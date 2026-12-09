import 'dart:async' show StreamSubscription, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/app.dart';

/// The rooms the viewer watched, newest first, capped at the settings
/// surface's choice ([HistoryLimitController.fallback] before one is
/// stored) — one fact, one constant: the cap the repository trims to and
/// the cap the settings page opens on read from the same place.
///
/// A watch record is the room as it was last seen plus the moment the
/// viewing ended; watching again moves the record to the top (it does not
/// duplicate). The entry's key is the room's identity — `platform:roomId`.
final class HistoryRepository {
  /// Serves the [store] (the `history` namespace).
  HistoryRepository(this.store);

  /// The history store: identity key → the room's JSON with
  /// `lastWatchedAt` beside it.
  final JsonStore store;

  /// Emits after every committed change.
  Stream<void> watch() => store.watch();

  /// The watched rooms with their watch moments, newest watch first — the
  /// page groups them by day (the reference's history sections). The
  /// moments answer in the viewer's own timezone: the stored text is UTC,
  /// and a day cut from the UTC fields puts the after-midnight watches of
  /// a Shanghai evening under yesterday. A row whose shape is not a room's
  /// (an out-of-store writer, a damaged line) is skipped, the way the
  /// storage layer skips undecodable lines — one bad row must not turn the
  /// whole page into an error widget.
  List<(LiveRoom, DateTime)> entries() {
    final ordered = _newestFirst(store.entries.entries.toList());
    return [
      // The sort already parsed each row's moment; re-reading it here would
      // decode the same JSON a second time for nothing.
      for (final (entry, _, watchedAt) in ordered)
        if (_roomOf(entry.value) case final room?) (room, watchedAt.toLocal()),
    ];
  }

  /// Records a viewing of [room] that ended [at], trimming past [limit]:
  /// the stored entry moves to the top with the room as it was last seen
  /// and the new moment. A stored row that no longer parses is replaced
  /// whole rather than merged.
  Future<void> record(LiveRoom room, DateTime at, {int limit = HistoryLimitController.fallback}) async {
    final key = room.ref.identityKey;
    final stored = store.get(key);
    final previous = stored == null ? null : _roomOf(stored);
    final merged = previous == null ? room : previous.mergedWith(room);
    final json = {...merged.toJson(), 'lastWatchedAt': at.toIso8601String()};
    await store.put(key, json);
    // The record is in — committed, visible to the watch stream and the
    // next launch alike. A trim that trips must not say "record failed"
    // over it (the follow tags' partial-commit rule): the failure lands in
    // the log, and the next record re-attempts the cap.
    try {
      await _trim(limit);
    } on Object catch (error) {
      appLog.forCategory('history.trim').warning('history trim failed', fields: {'error': '$error'});
    }
  }

  /// Applies the cap now: a lowered limit takes effect on save, not on the
  /// next watch.
  Future<void> trim({int? limit}) => _trim(limit ?? HistoryLimitController.fallback);

  /// Replaces every stored record [rooms] carries with its fresher read,
  /// in one write: a refresh pass is one broadcast, not one per record.
  /// Watch moments stay, and records no longer stored are skipped.
  Future<void> updateAll(Iterable<LiveRoom> rooms) async {
    // A record queued behind this pass commits first: the snapshot below
    // would otherwise read its old moment and the bulk write roll the
    // fresh one back. Covers this isolate's writes; another window's race
    // stays with the store's own write chain.
    await store.flush();
    final updates = <String, Map<String, Object?>>{};
    for (final room in rooms) {
      final key = room.ref.identityKey;
      final stored = store.get(key);
      if (stored == null) continue;
      final previous = _roomOf(stored);
      if (previous == null) continue;
      final watchedAt = _watchedAt(stored);
      final merged = previous.mergedWith(room);
      updates[key] = {...merged.toJson(), 'lastWatchedAt': watchedAt.toIso8601String()};
    }
    if (updates.isNotEmpty) await store.putAll(updates);
  }

  /// Drops the record behind [identityKey]; answers whether it left.
  /// A room never watched is a no-op. [watchedShown] is the moment the
  /// card the viewer confirmed on carried: a record watched again since
  /// then has moved on, and the version the viewer was looking at is not
  /// theirs to delete (the clear rule below; another window's write lands
  /// between the render and the confirm) — the guard answers false and
  /// the page's toast says the record stays, not that it left.
  Future<bool> remove(String identityKey, {required DateTime watchedShown}) async {
    final stored = store.get(identityKey);
    if (stored == null) return false;
    if (_watchedAt(stored).toUtc() != watchedShown.toUtc()) return false;
    await store.delete(identityKey);
    return true;
  }

  /// Drops the records of [shown] — what the page displayed when the user
  /// chose clear, moments included: an entry watched again since then has
  /// moved on, and the version the viewer was looking at is not theirs to
  /// delete (another window's RPC write lands between the render and the
  /// confirm). Answers how many actually left, so the toast counts the
  /// removal, not the ask. The moments compare as instants: the page
  /// holds them in the viewer's timezone, the store keeps UTC, and the
  /// same moment answers both.
  Future<int> clear(Iterable<(LiveRoom, DateTime)> shown) async {
    final stale = <String>[];
    for (final (room, watchedAt) in shown) {
      final key = room.ref.identityKey;
      final stored = store.get(key);
      if (stored == null) continue;
      if (_watchedAt(stored).toUtc() != watchedAt.toUtc()) continue;
      stale.add(key);
    }
    if (stale.isNotEmpty) await store.deleteAll(stale);
    return stale.length;
  }

  /// Keeps the newest [limit] records; a cap of zero or less is the 不设上限
  /// choice and keeps them all, so nothing is deleted.
  Future<void> _trim(int limit) async {
    if (limit <= 0) return;
    final ordered = _newestFirst(store.entries.entries.toList());
    final excess = [for (final (entry, _, _) in ordered.skip(limit)) entry.key];
    if (excess.isNotEmpty) await store.deleteAll(excess);
  }

  /// The records newest watch first; equal moments keep the store's own
  /// insertion order. `List.sort` is not stable — two records written
  /// inside one clock tick would otherwise trade places between reads,
  /// and the page would shuffle them on every rebuild — so the insertion
  /// index rides along as the tie-break and the order is a fact. Each
  /// row's moment is parsed once before the sort: a comparator that
  /// decoded both sides on every comparison would re-read the whole file
  /// n·log n times per call (and this runs on every store event, on the
  /// UI isolate).
  static List<(MapEntry<String, Object?>, int, DateTime)> _newestFirst(List<MapEntry<String, Object?>> records) =>
      [for (final (index, entry) in records.indexed) (entry, index, _watchedAt(entry.value))]..sort((a, b) {
        final byTime = b.$3.compareTo(a.$3);
        return byTime != 0 ? byTime : a.$2.compareTo(b.$2);
      });

  /// The entry's watch moment; entries without one (from a future writer)
  /// sort oldest.
  static DateTime _watchedAt(Object? value) {
    // A typed field gate, not a cast (the follow tags' read rule): a stored
    // moment that is not a string (a damaged line, a foreign writer) reads
    // as no moment — oldest — instead of throwing past the row-skip
    // promise every caller leans on.
    final raw = _jsonOf(value)['lastWatchedAt'];
    return DateTime.tryParse(raw is String ? raw : '') ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  /// The stored room, or null when the row's shape is not a room's (an
  /// out-of-store writer, a damaged line): callers skip it, the way the
  /// storage layer skips undecodable lines.
  static LiveRoom? _roomOf(Object? value) {
    try {
      return LiveRoom.fromJson(_jsonOf(value));
    } on Object {
      return null;
    }
  }

  /// The storage value as the JSON the room serializer reads; a value that
  /// is no map at all (null, a list) reads as an empty row, so the room
  /// parser and the watch moment fall back instead of throwing past the
  /// page's own error handling.
  static Map<String, Object?> _jsonOf(Object? value) => switch (value) {
    final Map<String, Object?> value => value,
    final Map<dynamic, dynamic> value => Map<String, Object?>.from(value),
    _ => const {},
  };
}

/// How long a namespace may take to open before the wait is declared: the
/// open is normally a few milliseconds. A failure surfaces as the future's
/// error instead of hanging the page forever (the follows repository's own
/// timeout — this file's own "a store that never opens throws" comments
/// need the wait to be bounded to hold).
const Duration _storeOpenTimeout = Duration(seconds: 8);

/// The history repository (one namespace, one process).
final historyRepositoryProvider = FutureProvider<HistoryRepository>((ref) async {
  final store = await StorageStores.instance.openStore('history').timeout(_storeOpenTimeout);
  return HistoryRepository(store);
});

/// What the history page holds: the watched rooms with their watch
/// moments, whether the repository has opened yet, and the open failure.
typedef HistoryState = ({bool ready, List<(LiveRoom, DateTime)> records, String? error});

/// Mirrors the history repository into the widget tree, like the follows
/// controller beside it; a change committed in another window arrives over
/// the store's watch stream.
class HistoryController extends Notifier<HistoryState> {
  StreamSubscription<void>? _subscription;

  /// The store this state is subscribed to. The cancel of a retired store's
  /// stream is unawaited, so its last words can land after the new
  /// subscription exists — the areas mirror keeps the same identical rule
  /// for the same re-subscribe (a retry opens a new store).
  HistoryRepository? _subscribed;

  @override
  HistoryState build() {
    ref.onDispose(() {
      final subscription = _subscription;
      _subscription = null;
      // The identical gate in [_refresh]/[_fail] is the only shield over
      // `state=`: kept pointing at the retired store, an event landing
      // after this unmount would pass it (both sides retired) and fault
      // writing state on an unmounted notifier — the cancel above is only
      // promised once its future settles (the follows mirror's own line).
      _subscribed = null;
      unawaited(subscription?.cancel() ?? Future<void>.value());
    });
    final repository = ref.watch(historyRepositoryProvider);
    switch (repository) {
      case AsyncData(:final value):
        // The notifier instance survives a rebuild, and the repository
        // behind it can change (a retry opens a new store): re-subscribe
        // every build, or the stale field would silence the new store's
        // watch stream for good.
        unawaited(_subscription?.cancel() ?? Future<void>.value());
        _subscribed = value;
        _subscription = value.watch().listen(
          (_) => _refresh(value),
          onError: (Object error, StackTrace _) {
            // The plain watch stream adds no errors today, but a retired
            // store's last words must not fault the mirror at all — the
            // guard answers before the event is even looked at.
            if (identical(value, _subscribed)) _fail(value, error);
          },
        );
        _refresh(value);
        return state;
      case AsyncError(:final error):
        unawaited(_subscription?.cancel() ?? Future<void>.value());
        _subscription = null;
        _subscribed = null;
        return (ready: false, records: const [], error: error.toString());
      default:
        // Loading mirrors the areas store mirror: a retry that lands the
        // repository provider back in loading must drop the retired store's
        // subscription, or its last write would re-light this mirror with
        // ready old data while the page is showing the reopening skeleton.
        unawaited(_subscription?.cancel() ?? Future<void>.value());
        _subscription = null;
        _subscribed = null;
        return (ready: false, records: const [], error: null);
    }
  }

  void _refresh(HistoryRepository repository) {
    // A store swap cancels the old stream without awaiting it, so its last
    // event can land after the new subscription exists: only the store this
    // state is subscribed to may write the mirror — a retired store's
    // in-flight event must not overwrite the new one's answer.
    if (!identical(repository, _subscribed)) return;
    state = (ready: true, records: repository.entries(), error: null);
  }

  /// The mirror faults with the store's stream: the page's retry reopens it.
  void _fail(HistoryRepository repository, Object error) {
    if (!identical(repository, _subscribed)) return;
    state = (ready: false, records: const [], error: error.toString());
  }

  /// Records a viewing of [room] ending now, at the history cap the
  /// settings surface chose. A store still opening on this session's first
  /// watch is waited for, not skipped — nothing else has opened this
  /// provider yet, and a silently dropped record reads as a lost one; a
  /// store that never opens throws, and the room side's catch says so.
  Future<void> record(LiveRoom room) async {
    final limit = ref.read(historyLimitProvider);
    // Reading `future` waits for the open this session's first watch starts;
    // a completed provider answers at once. A store that never opens throws
    // here, and the room side's catch says so.
    final repository = await ref.read(historyRepositoryProvider.future);
    await repository.record(room, DateTime.now().toUtc(), limit: limit);
  }

  /// Applies the cap the settings chose right away (the limit dialog's
  /// save): a lowered cap must not wait for the next watch to take effect.
  /// Answers whether the trim wrote: a repository that never opened skips
  /// it silently, and the dialog's save must speak of that skip instead of
  /// letting the page toast a success over nothing written.
  Future<bool> trimTo(int limit) async {
    final repository = ref.read(historyRepositoryProvider).value;
    if (repository == null) return false;
    await repository.trim(limit: limit);
    return true;
  }

  /// Re-reads [rooms] through each platform's refresh capability, keeping
  /// the watch moments; answers how many could not be refreshed. The pass
  /// runs a worker pool — one slow platform occupies its slot, not the
  /// whole list — and lands as one write.
  Future<int> refreshRooms(List<LiveRoom> rooms, {void Function(int done, int total)? onProgress}) async {
    final repository = ref.read(historyRepositoryProvider).value;
    if (repository == null) return rooms.length;
    final sites = ref.read(sitesProvider);
    final concurrency = ref.read(maxConcurrentRefreshProvider).clamp(1, 20);
    var failed = 0;
    var done = 0;
    var next = 0;
    final fresh = <LiveRoom>[];
    onProgress?.call(done, rooms.length);

    Future<void> worker() async {
      while (next < rooms.length) {
        final room = rooms[next++];
        try {
          final refresh = sites.getById(room.ref.platform)?.capability<LiveRoomRefresh>();
          if (refresh == null) {
            failed++;
            continue;
          }
          final answer = await refresh.getRoomForRefresh(roomId: room.ref.roomId);
          await answer.match(
            (_) async {
              failed++;
            },
            (updated) async {
              fresh.add(updated);
            },
          );
        } on Object catch (error) {
          // One unreachable room must not abort the rest of the pass.
          failed++;
          // The platform and the room go in the log: a history entry that
          // never refreshes must name the site that refuses it (the
          // follows pass's own rule).
          appLog
              .forCategory('history.refresh')
              .warning(
                'history refresh failed',
                fields: {'platform': room.ref.platform, 'room': room.ref.roomId, 'error': '$error'},
              );
        } finally {
          onProgress?.call(++done, rooms.length);
        }
      }
    }

    await Future.wait(<Future<void>>[for (var i = 0; i < concurrency; i++) worker()]);
    if (fresh.isNotEmpty) await repository.updateAll(fresh);
    return failed;
  }

  /// Drops one record: [watchedShown] is the moment the confirmed card
  /// carried; a record watched again since then stays (the clear rule).
  /// Answers whether it left, so the page can say so.
  Future<bool> remove(String identityKey, {required DateTime watchedShown}) {
    final repository = ref.read(historyRepositoryProvider).value;
    if (repository == null) return Future<bool>.syncValue(false);
    return repository.remove(identityKey, watchedShown: watchedShown);
  }

  /// Drops the records the page showed, moments included: a record watched
  /// again since the page rendered stays. Answers how many left.
  Future<int> clear(Iterable<(LiveRoom, DateTime)> shown) {
    final repository = ref.read(historyRepositoryProvider).value;
    if (repository == null) return Future<int>.syncValue(0);
    return repository.clear(shown);
  }
}

/// The history page's state.
final historyProvider = NotifierProvider<HistoryController, HistoryState>(HistoryController.new);
