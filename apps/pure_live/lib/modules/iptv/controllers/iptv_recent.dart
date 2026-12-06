import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/app/logging/app_log.dart' show appLog;

/// The preference the IPTV module's watch history is kept under.
const String kIptvRecentKey = 'iptv.recent';

/// How many channels the history keeps — the reference's 最近观看 is a way
/// back to what was just on, not an archive.
const int kIptvRecentLimit = 100;

/// One channel the viewer played, and when.
@immutable
final class IptvRecentEntry {
  /// A history record.
  const IptvRecentEntry({required this.channelId, required this.watchedAt});

  /// The library's channel id (stable across playlist re-imports).
  final String channelId;

  /// When it was last opened.
  final DateTime watchedAt;
}

/// The channels the viewer played, newest first.
///
/// The history follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored list on the next played channel.
final class IptvRecentController extends Notifier<List<IptvRecentEntry>> {
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  @override
  List<IptvRecentEntry> build() {
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(kIptvRecentKey)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _read();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the history on its last read; the
        // next played channel writes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _read();
  }

  static List<IptvRecentEntry> _read() {
    try {
      final raw = StoragePrefs.getString(kIptvRecentKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      // The limit is the list's invariant, not just a write-side trim: a
      // backup restored straight into the store can carry more, and the
      // newest-first order the writer keeps says which to keep.
      return [for (final entry in json) ?_parse(entry)].take(kIptvRecentLimit).toList(growable: false);
    } on Object catch (error) {
      // A document-level failure (unreadable store, malformed JSON) reads as
      // an empty history — but the next record() writes a single-entry list
      // over this key, so say why the old one went away before it does.
      appLog.forCategory('iptv.recent').warning('recent history unreadable', fields: {'error': '$error'});
      return const [];
    }
  }

  /// Moves [channelId] to the front of the history.
  Future<void> record(String channelId) async {
    final now = DateTime.now();
    state = [
      IptvRecentEntry(channelId: channelId, watchedAt: now),
      for (final entry in state)
        if (entry.channelId != channelId) entry,
    ].take(kIptvRecentLimit).toList();
    await _save();
  }

  /// Drops one channel from the history.
  Future<void> remove(String channelId) async {
    state = [
      for (final entry in state)
        if (entry.channelId != channelId) entry,
    ];
    await _save();
  }

  /// Drops every channel.
  Future<void> clear() async {
    state = const [];
    await _save();
  }

  Future<void> _save() async {
    try {
      await StoragePrefs.setString(
        kIptvRecentKey,
        jsonEncode([
          for (final entry in state) {'id': entry.channelId, 'at': entry.watchedAt.millisecondsSinceEpoch},
        ]),
      );
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  static IptvRecentEntry? _parse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final at = json['at'];
    // A wrong-typed field is this row's fault, not the file's: the row is
    // skipped and the rest of the history survives (the outer read's
    // catch-all would drop every row for one bad line).
    if (id is! String || id.isEmpty || at is! num) return null;
    try {
      return IptvRecentEntry(channelId: id, watchedAt: DateTime.fromMillisecondsSinceEpoch(at.toInt()));
    } on Object {
      return null;
    }
  }
}

/// The IPTV module's watch history.
final iptvRecentProvider = NotifierProvider<IptvRecentController, List<IptvRecentEntry>>(IptvRecentController.new);
