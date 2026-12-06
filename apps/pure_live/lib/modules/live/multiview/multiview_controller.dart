import 'dart:async' show StreamSubscription, unawaited;
import 'dart:convert' show jsonDecode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart' show LiveRoom, LiveRoomRefIdentity;
import 'package:live_storage/live_storage.dart';
import 'package:pure_live/app/logging/app_log.dart' show appLog;

/// Maximum number of concurrent panes supported on a multiview wall.
const int kMultiviewMaxPanes = 9;

/// The pane cap a device answers for: a TV holds fewer live engines than
/// the desktop cap above. The page's assign and the playback shell's
/// restore both read this one number, so a wall document saved on a
/// bigger device cannot grow either path past what this one runs.
int multiviewPaneCapOf({required bool isTv}) => isTv ? 6 : kMultiviewMaxPanes;

/// The arrangements of the wall: adaptive auto grid plus explicit 1–9 pane
/// layouts, including focus (1+3 / 1+5) and strip shapes.
enum MultiviewLayout {
  /// Automatically picks the tightest balanced grid for the active room count
  /// (1→1×1, 2→1×2, 3→1+2, 4→2×2, 5–6→2×3, 7–9→3×3), up to 9 panes.
  auto(kMultiviewMaxPanes),

  /// One pane.
  single(1),

  /// Two side by side.
  dual(2),

  /// Two by two.
  quad(4),

  /// One large pane and three small ones beside it (or below it, when
  /// that leaves the large pane more room).
  focus(4),

  /// Three columns by two rows (6 panes).
  six(6),

  /// One large pane and five small ones in a rail (6 panes).
  focusSix(6),

  /// Three by three (9 panes).
  nine(9),

  /// Four equal panes in a row — or in a column, when the wall is taller
  /// than it is wide.
  strip(4);

  MultiviewLayout(this.panes);

  /// Panes the layout holds.
  final int panes;

  /// Whether this arrangement promotes one large focused pane beside a rail.
  bool get isFocus => this == MultiviewLayout.focus || this == MultiviewLayout.focusSix;

  /// Whether this arrangement adapts its visible grid to the number of rooms.
  bool get isAuto => this == MultiviewLayout.auto;

  /// The next larger arrangement when adding a room onto a full wall, or null
  /// when already at maximum capacity.
  MultiviewLayout? get nextExpanded => switch (this) {
    MultiviewLayout.single => MultiviewLayout.dual,
    MultiviewLayout.dual => MultiviewLayout.quad,
    MultiviewLayout.quad || MultiviewLayout.strip => MultiviewLayout.six,
    MultiviewLayout.focus => MultiviewLayout.focusSix,
    MultiviewLayout.six || MultiviewLayout.focusSix => MultiviewLayout.nine,
    MultiviewLayout.nine || MultiviewLayout.auto => null,
  };
}

/// Outcome of adding a room to the wall via [MultiviewController.addRoom].
typedef MultiviewAddResult = ({int? slot, bool upgraded});

/// The layout a wall that never stored one starts with (the reference's
/// default arrangement).
const MultiviewLayout _defaultLayout = MultiviewLayout.quad;

/// The key the wall document sits under (the store holds exactly this one
/// entry).
const String _documentKey = 'current';

/// The wall's arrangement: the layout and, per slot, the identity of the
/// room it holds — `platform:roomId`, like a follow — or null while the
/// slot is empty. `error` carries what went wrong when the store never
/// opened, so the page can say so instead of spinning.
typedef MultiviewState = ({bool ready, MultiviewLayout layout, List<String?> slots, String? error});

/// The wall before it can be read: the default arrangement, every slot empty,
/// and whatever the open answered when it did not open.
MultiviewState pendingMultiview({String? error}) =>
    (ready: false, layout: _defaultLayout, slots: List<String?>.filled(_defaultLayout.panes, null), error: error);

/// The multiview store (the reference's last-arrangement meta entry): one
/// store holding one JSON map — the layout and the slots — so a revisit
/// opens the same wall. The video tiles themselves arrive later with the
/// player stack (`media_core_multiview`); until then the wall and its
/// pane picker arrange rooms, and the store keeps the arrangement between
/// visits.
final class MultiviewRepository {
  /// Serves the [store] (the `multiview` namespace, its one value the
  /// wall's JSON as a plain object).
  MultiviewRepository(this.store);

  /// The multiview store: the wall document under its one key.
  final JsonStore store;

  /// Emits after every committed change.
  Stream<void> watch() => store.watch();

  /// The wall as it was last stored; a store without one starts a four-slot
  /// wall with every slot empty, and a document that lost its shape
  /// (an unknown layout, entries that are not room identities) keeps
  /// what still reads.
  MultiviewState load() {
    final stored = store.get(_documentKey);
    if (stored == null) {
      return (
        ready: true,
        layout: _defaultLayout,
        slots: List<String?>.filled(_defaultLayout.panes, null),
        error: null,
      );
    }
    final json = jsonOf(stored);
    if (json == null) {
      // A document this build cannot read is an empty wall, not a broken
      // page: the layout and the slots both have honest defaults.
      return (
        ready: true,
        layout: _defaultLayout,
        slots: List<String?>.filled(_defaultLayout.panes, null),
        error: null,
      );
    }
    final layout = _layoutOf(json['layout']);
    return (ready: true, layout: layout, slots: _slotsOf(json['slots'], layout.panes), error: null);
  }

  /// The stored document as a map, however the store handed it over: a map
  /// of its own, any other map shape, or JSON text. Anything else is no
  /// document.
  static Map<String, Object?>? jsonOf(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return Map<String, Object?>.from(value);
    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return Map<String, Object?>.from(decoded);
      } on FormatException {
        // Not JSON either; the caller falls back to the default wall.
      }
    }
    return null;
  }

  /// Stores [layout] and [slots] whole, replacing the wall document.
  Future<void> save({required MultiviewLayout layout, required List<String?> slots}) =>
      store.put(_documentKey, {'layout': layout.name, 'slots': slots});

  /// The stored layout; the pane counts walls stored before the focus
  /// layout existed still read, and a value out of the enum is the
  /// default.
  static MultiviewLayout _layoutOf(Object? raw) {
    if (raw is String) {
      for (final layout in MultiviewLayout.values) {
        if (layout.name == raw) return layout;
      }
    }
    if (raw is int) {
      return switch (raw) {
        1 => MultiviewLayout.single,
        2 => MultiviewLayout.dual,
        // The pre-string documents could hold a six or nine pane wall; a
        // quad would silently drop the rooms past the fourth slot.
        >= 9 => MultiviewLayout.nine,
        >= 6 => MultiviewLayout.six,
        _ => MultiviewLayout.quad,
      };
    }
    return _defaultLayout;
  }

  /// The stored slots cut or padded to [count]; an entry that is not a
  /// room identity reads as an empty slot.
  static List<String?> _slotsOf(Object? raw, int count) {
    final stored = raw is List ? raw : const <Object?>[];
    return List<String?>.generate(count, (index) {
      if (index >= stored.length) return null;
      final entry = stored[index];
      return entry is String && entry.isNotEmpty ? entry : null;
    });
  }
}

/// How long a namespace may take to open before the wait is declared: the
/// open is normally a few milliseconds, and an undeclared one is a wall
/// that never arrives — the page would only ever show its spinner.
const Duration _storeOpenTimeout = Duration(seconds: 8);

/// The multiview repository (one namespace, one process).
final multiviewRepositoryProvider = FutureProvider<MultiviewRepository>((ref) async {
  final store = await StorageStores.instance.openStore('multiview').timeout(_storeOpenTimeout);
  return MultiviewRepository(store);
});

/// Mirrors the multiview repository into the widget tree: it loads once
/// the repository opens and follows its watch stream, so every change
/// lands at once. Every mutation writes the whole wall document, so the
/// store is always the one truth — the pane picker, a later video stack
/// or another surface may change the wall from anywhere.
final class MultiviewController extends Notifier<MultiviewState> {
  StreamSubscription<void>? _subscription;

  /// The repository the subscription listens to: a wall-failure retry
  /// rebuilds only the repository, and a kept subscription would keep
  /// listening to the old store while every later write lands in the new
  /// one — the wall would freeze for the rest of the session.
  MultiviewRepository? _subscribed;

  @override
  MultiviewState build() {
    // Riverpod runs the previous build's onDispose listeners before every
    // rebuild (this notifier survives an invalidate), so the cancel also
    // fires when the repository instance is kept; nulling both fields lets
    // the identical check below re-arm the stream instead of holding a
    // cancelled one forever — the recording_repository twin carries the
    // same fix with the same words.
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _subscription = null;
      _subscribed = null;
    });
    final repository = ref.watch(multiviewRepositoryProvider);
    // Every state the open can be in lands here: loading keeps the page's
    // spinner, an error (a failed database open, a store that never
    // answered) reaches the page as words with a retry, and data mirrors
    // the stored wall.
    switch (repository) {
      case AsyncData(:final value):
        if (!identical(_subscribed, value) || _subscription == null) {
          unawaited(_subscription?.cancel() ?? Future<void>.value());
          _subscribed = value;
          _subscription = value.watch().listen(
            (_) => _refresh(value),
            onError: (Object _) {
              // A watch stream that dies leaves the mirror on its last read;
              // an explicit reload or the page's own pull brings it back.
            },
          );
        }
        _refresh(value);
        return state;
      case AsyncError(:final error):
        unawaited(_subscription?.cancel() ?? Future<void>.value());
        _subscription = null;
        _subscribed = null;
        // The wall's empty state shows the store's own words; the log keeps
        // the full record so a repeated failure is diagnosable afterwards.
        appLog.forCategory('multiview').warning('the wall store failed to open', fields: {'error': '$error'});
        return pendingMultiview(error: error.toString());
      default:
        return pendingMultiview();
    }
  }

  void _refresh(MultiviewRepository repository) {
    // An event queued as the provider tears down can land after the
    // dispose-time cancel: writing a closed notifier throws.
    if (!ref.mounted) return;
    state = repository.load();
  }

  /// The repository while the wall is loaded; null before it opens (the
  /// page waits for it, so a write never lands before the first read and
  /// wipes the stored wall with the empty default).
  MultiviewRepository? get _repository {
    final repository = ref.read(multiviewRepositoryProvider).value;
    if (repository == null || !state.ready) return null;
    return repository;
  }

  /// Changes the layout: the first slots keep their rooms, the ones beyond
  /// the new layout's size give them up.
  Future<void> setLayout(MultiviewLayout layout) async {
    final repository = _repository;
    if (repository == null) return;
    final slots = [
      for (var index = 0; index < layout.panes; index++)
        if (index < state.slots.length) state.slots[index] else null,
    ];
    await _save(repository, layout: layout, slots: slots);
  }

  /// The writes themselves run through one queue: a save and its refresh
  /// travel as one unit, so an engine-driven reassignment (a room switch
  /// firing mid-edit) can never interleave between them and leave the next
  /// writer a mirror caught mid-write. Overlapping slot edits still resolve
  /// last write wins — the queue serializes store traffic, not the slot
  /// arithmetic. The watch stream stays for writers this process cannot
  /// see coming.
  Future<void> _queue = Future<void>.value();

  /// Writes the wall and re-reads it before returning: every mutation
  /// computes from the mirrored state, and the mirror is refreshed by the
  /// store's watch stream on its own schedule — two awaited mutations in a
  /// row would otherwise read a stale mirror and the second write would
  /// erase the first (a quick pair of picks losing the earlier room).
  Future<void> _save(MultiviewRepository repository, {required MultiviewLayout layout, required List<String?> slots}) {
    final run = _queue.then((_) async {
      await repository.save(layout: layout, slots: slots);
      _refresh(repository);
    });
    // A failing write must not wedge the queue for every writer after it.
    _queue = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  /// Puts [room] into slot [index], replacing whoever was there. A room
  /// already on the wall moves: its old slot empties, so one room is never
  /// carried by two panes' engine sessions — the same no-duplicate rule
  /// [addRoom] keeps, without which removeRoomByKey would clear only the
  /// first match.
  Future<void> assign(int index, LiveRoom room) async {
    final repository = _repository;
    if (repository == null || index < 0 || index >= state.slots.length) return;
    final key = room.ref.identityKey;
    final slots = [...state.slots];
    final existing = slots.indexOf(key);
    if (existing >= 0 && existing != index) slots[existing] = null;
    slots[index] = key;
    await _save(repository, layout: state.layout, slots: slots);
  }

  /// Empties slot [index]; a slot never filled is a no-op.
  Future<void> clearSlot(int index) async {
    final repository = _repository;
    if (repository == null || index < 0 || index >= state.slots.length) return;
    if (state.slots[index] == null) return;
    final slots = [...state.slots];
    slots[index] = null;
    await _save(repository, layout: state.layout, slots: slots);
  }

  /// Exchanges the rooms of slots [a] and [b]; an empty slot trades its
  /// emptiness (a move). Two empty slots, an index out of the wall, or an
  /// exchange that would leave the wall unchanged are a no-op — the save
  /// only pays for a wall that actually moved.
  Future<void> swapSlots(int a, int b) async {
    final repository = _repository;
    if (repository == null || a == b) return;
    if (a < 0 || b < 0 || a >= state.slots.length || b >= state.slots.length) return;
    if (state.slots[a] == state.slots[b]) return;
    final slots = [...state.slots];
    final held = slots[a];
    slots[a] = slots[b];
    slots[b] = held;
    await _save(repository, layout: state.layout, slots: slots);
  }

  /// Adds [room] into the first empty slot, automatically upgrading the layout
  /// up to [maxPanes] when the current grid is full. If the room is already on
  /// the wall, returns its existing slot without duplicating it.
  Future<MultiviewAddResult> addRoom(LiveRoom room, {int maxPanes = kMultiviewMaxPanes}) async {
    final repository = _repository;
    if (repository == null) return (slot: null, upgraded: false);
    final key = room.ref.identityKey;
    final existing = state.slots.indexOf(key);
    if (existing >= 0) return (slot: existing, upgraded: false);

    final limit = maxPanes.clamp(1, kMultiviewMaxPanes);
    final activeCount = state.slots.where((entry) => entry != null).length;
    if (activeCount >= limit) return (slot: null, upgraded: false);

    final empty = state.slots.indexOf(null);
    if (empty >= 0 && empty < limit) {
      final slots = [...state.slots];
      slots[empty] = key;
      await _save(repository, layout: state.layout, slots: slots);
      return (slot: empty, upgraded: false);
    }

    // Current fixed layout is full: step up to the next larger arrangement.
    // One step is enough — the slots always match the layout's pane count
    // (load and setLayout trim to it), and nextExpanded is strictly larger.
    final nextLayout = state.layout.nextExpanded;
    if (nextLayout == null) return (slot: null, upgraded: false);
    final expanded = [
      for (var index = 0; index < nextLayout.panes; index++)
        if (index < state.slots.length) state.slots[index] else null,
    ];
    final target = expanded.indexOf(null);
    if (target < 0 || target >= limit) return (slot: null, upgraded: false);
    expanded[target] = key;
    await _save(repository, layout: nextLayout, slots: expanded);
    return (slot: target, upgraded: true);
  }

  /// Fills empty slots from [rooms] in one write, optionally upgrading the
  /// layout when [autoExpand] is true. Returns how many new rooms were placed.
  Future<int> addRooms(Iterable<LiveRoom> rooms, {bool autoExpand = false, int maxPanes = kMultiviewMaxPanes}) async {
    final repository = _repository;
    if (repository == null) return 0;
    final limit = maxPanes.clamp(1, kMultiviewMaxPanes);
    var layout = state.layout;
    var slots = [...state.slots];
    final existing = <String>{for (final key in slots) ?key};
    var added = 0;
    for (final room in rooms) {
      final key = room.ref.identityKey;
      if (existing.contains(key)) continue;
      final activeCount = slots.where((entry) => entry != null).length;
      if (activeCount >= limit) break;
      var empty = slots.indexOf(null);
      if (empty < 0 || empty >= limit) {
        if (!autoExpand) break;
        final next = layout.nextExpanded;
        if (next == null) break;
        layout = next;
        slots = [
          for (var index = 0; index < layout.panes; index++)
            if (index < slots.length) slots[index] else null,
        ];
        empty = slots.indexOf(null);
        if (empty < 0 || empty >= limit) break;
      }
      slots[empty] = key;
      existing.add(key);
      added++;
    }
    if (added == 0) return 0;
    await _save(repository, layout: layout, slots: slots);
    return added;
  }

  /// Removes the room identified by [identityKey] from whichever slot holds it.
  Future<bool> removeRoomByKey(String identityKey) async {
    final repository = _repository;
    if (repository == null) return false;
    final index = state.slots.indexOf(identityKey);
    if (index < 0) return false;
    final slots = [...state.slots];
    slots[index] = null;
    await _save(repository, layout: state.layout, slots: slots);
    return true;
  }

  /// Empties every slot in the current layout in one write.
  Future<void> clearAll() async {
    final repository = _repository;
    if (repository == null) return;
    if (state.slots.every((entry) => entry == null)) return;
    await _save(repository, layout: state.layout, slots: List<String?>.filled(state.layout.panes, null));
  }
}

/// The multiview wall's state.
final multiviewProvider = NotifierProvider<MultiviewController, MultiviewState>(MultiviewController.new);
