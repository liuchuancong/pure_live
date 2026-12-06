import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/app.dart';
import 'package:pure_live/modules/live/favorites/data/follow_repository.dart' show followsProvider;

/// The longest tag name the editor takes (the reference's `TagStore.maxNameLength`).
const int kFollowTagNameMaxLength = 15;

/// The longest tag note the editor takes (the reference's `maxDescriptionLength`).
const int kFollowTagDescriptionMaxLength = 40;

/// One local follow group: a name (and an optional note) the viewer made and
/// the id rooms carry in their `RoomLocal.tagIds`.
typedef FollowTag = ({String id, String name, String description});

const String _tagsKey = 'follow.tags';

/// The viewer's follow tags, stored as one JSON list under `follow.tags`.
///
/// Tags are local (never a platform's own): a room joins them through its
/// stored `RoomLocal.tagIds`, and removing a tag strips its id from every
/// follow, so no room keeps pointing at a tag the picker no longer offers.
/// The list's own order is the order the favorites' tag strip shows.
final class FollowTagsController extends Notifier<List<FollowTag>> {
  StreamSubscription<Set<String>>? _subscription;

  /// The read after a write, settled like the vod shelf's watch — one read
  /// shortly after a burst of broadcasts instead of one per event.
  Timer? _reload;

  @override
  List<FollowTag> build() {
    // The library follows the store, not its own writes: a restored backup
    // lands in `follow.tags` behind this provider's back, and a library
    // still holding its pre-restore snapshot would stamp the restored tags
    // flat on the next add/rename/move (the vod shelf's watch rule).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(_tagsKey)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _read();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the library on its last read; the
        // next launch's read brings it back.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _read();
  }

  /// The tags on disk, corrupted rows dropped one field at a time.
  static List<FollowTag> _read() {
    try {
      final raw = StoragePrefs.getString(_tagsKey);
      if (raw == null || raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        // A foreign document (a hand edit, a restored backup) reads as an
        // empty library here; the log keeps that diagnosable before the
        // next write persists the loss over the originals.
        appLog.forCategory('favorites.tags').warning('follow.tags not a list; reading as empty');
        return const [];
      }
      return [
        for (final entry in decoded)
          if (entry is Map && entry['id'] is String && entry['name'] is String)
            (
              id: entry['id'] as String,
              name: (entry['name'] as String).trim(),
              // A typed field gate, not a cast: a corrupted description (a
              // hand edit, a restored backup) must drop one optional string,
              // not fault the whole read into an empty library that the
              // next write then persists over the originals.
              description: entry['description'] is String ? (entry['description'] as String).trim() : '',
            ),
      ].where((tag) => tag.name.isNotEmpty).toList(growable: false);
    } on Object catch (error) {
      appLog
          .forCategory('favorites.tags')
          .warning('follow.tags unreadable; reading as empty', fields: {'error': '$error'});
      return const [];
    }
  }

  /// Whether [name] is usable: not blank, and not another tag's name
  /// (names compare without case — two “游戏” tags would only confuse).
  bool nameUsable(String name, {String? excludingId}) {
    final folded = name.trim().toLowerCase();
    if (folded.isEmpty) return false;
    return !state.any((tag) => tag.id != excludingId && tag.name.toLowerCase() == folded);
  }

  /// Adds [raw] with an optional note as a tag; null when the name is blank
  /// or already present.
  Future<FollowTag?> add(String raw, {String description = ''}) async {
    final name = clip(raw.trim(), kFollowTagNameMaxLength);
    if (name.isEmpty || !nameUsable(name)) return null;
    final tag = (
      id: 'tag-${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      description: clip(description.trim(), kFollowTagDescriptionMaxLength),
    );
    final previous = state;
    state = [...state, tag];
    try {
      await _write();
    } on Object {
      // A write that threw did not take the tag: the list reverts, or the
      // session would go on showing (and refusing to re-add) a tag the
      // next launch will not have.
      state = previous;
      rethrow;
    }
    return tag;
  }

  /// Renames the tag behind [id], replacing its note; false when the tag is
  /// gone or the name is refused (blank, or another tag's).
  Future<bool> rename(String id, {required String name, String description = ''}) async {
    final clean = clip(name.trim(), kFollowTagNameMaxLength);
    if (clean.isEmpty || !nameUsable(clean, excludingId: id)) return false;
    if (!state.any((tag) => tag.id == id)) return false;
    final previous = state;
    state = [
      for (final tag in state)
        if (tag.id == id)
          (id: id, name: clean, description: clip(description.trim(), kFollowTagDescriptionMaxLength))
        else
          tag,
    ];
    try {
      await _write();
    } on Object {
      // The rename reverts with the failed write, like add's does.
      state = previous;
      rethrow;
    }
    return true;
  }

  /// Removes the tag behind [id] from the list and from every follow's
  /// `tagIds`.
  Future<void> remove(String id) async {
    if (!state.any((tag) => tag.id == id)) return;
    final previous = state;
    state = [
      for (final tag in state)
        if (tag.id != id) tag,
    ];
    try {
      await _write();
    } on Object {
      // The removal reverts with the failed write, like add's does: the pane
      // showing the tag gone while the toast says the save failed would put
      // the next launch's list against the session's.
      state = previous;
      rethrow;
    }
    // The rooms lose the dead id only once the removal landed: on the
    // reverted path the tag survived, so its membership is still the rooms'
    // own record — stripping there would empty a tag that never left.
    try {
      await ref.read(followsProvider.notifier).stripTag(id);
    } on Object catch (error) {
      // The deletion is committed and visible; only the rooms' sweep of the
      // now-dead id missed. Saying "save failed" here would lie about a tag
      // the pane is already showing gone, and the leftover id is inert — it
      // can never resolve again (a recreated tag mints a fresh id), so no
      // surface ever shows it. The log keeps the miss diagnosable.
      appLog.forCategory('favorites.tags').warning('tag removed; stripping rooms failed', fields: {'error': '$error'});
    }
  }

  /// Moves the item at [from] to [to] in the list's order (the favorites'
  /// tag strip follows it).
  Future<void> move(int from, int to) async {
    if (from == to || from < 0 || to < 0 || from >= state.length || to >= state.length) return;
    final previous = state;
    final next = [...state];
    next.insert(to, next.removeAt(from));
    state = next;
    try {
      await _write();
    } on Object {
      // The order reverts with the failed write, like add's does.
      state = previous;
      rethrow;
    }
  }

  /// Puts the tag behind [id] first (the reference's `pinToTop`).
  Future<void> pinToTop(String id) async {
    final index = state.indexWhere((tag) => tag.id == id);
    if (index <= 0) return;
    await move(index, 0);
  }

  /// The tag [id] names, when it still exists.
  FollowTag? byId(String id) {
    for (final tag in state) {
      if (tag.id == id) return tag;
    }
    return null;
  }

  /// Drops a tag name that is too long, rather than refusing a paste.
  /// Shared with the picker's "existing tag" lookup, which must compare the
  /// name [add] would have kept, not the paste itself.
  static String clip(String value, int maxLength) =>
      value.runes.length <= maxLength ? value : String.fromCharCodes(value.runes.take(maxLength));

  /// Persists the list. The await is part of the write: a failed store put
  /// throws to the caller, so the pane and the picker can name the failure
  /// instead of toasting a success the next launch will contradict.
  Future<void> _write() async {
    final encoded = jsonEncode([
      for (final tag in state) {'id': tag.id, 'name': tag.name, 'description': tag.description},
    ]);
    await StoragePrefs.setString(_tagsKey, encoded);
  }
}

/// The viewer's follow tags.
final followTagsProvider = NotifierProvider<FollowTagsController, List<FollowTag>>(FollowTagsController.new);
