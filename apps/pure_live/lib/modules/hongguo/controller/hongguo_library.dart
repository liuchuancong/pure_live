import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/modules/hongguo/controller/hongguo_client.dart'
    show hongguoClientProvider, hongguoFailureText;
import 'package:pure_live/modules/hongguo/controller/hongguo_models.dart';

/// One watch-history row: the series snapshot it needs to render on its
/// own, plus where playback stood.
@immutable
final class HongguoWatchProgress {
  /// Creates the row.
  const HongguoWatchProgress({
    required this.seriesId,
    required this.title,
    required this.cover,
    required this.episodeIndex,
    required this.episodeVid,
    required this.positionMs,
    required this.durationMs,
    required this.completed,
    required this.updatedAt,
    this.episodeCount = 0,
  });

  /// Reads the row from its stored form.
  factory HongguoWatchProgress.fromJson(Map<String, Object?> json) => HongguoWatchProgress(
    seriesId: json['seriesId'] is String ? json['seriesId']! as String : '',
    title: json['title'] is String ? json['title']! as String : '',
    cover: json['cover'] is String ? json['cover']! as String : '',
    episodeIndex: (json['episodeIndex'] as num?)?.toInt() ?? 1,
    episodeVid: json['episodeVid'] is String ? json['episodeVid']! as String : '',
    // The two clocks ride into the pages' `Duration(milliseconds:)` builds:
    // a restored document with a negative or astronomical cell would cost
    // the history row's build a debug crash and a garbled clock in release
    // (the vod library's read-side clamp rule; the row's own clock, not the
    // page's, absorbs the bad value).
    positionMs: ((json['positionMs'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30),
    durationMs: ((json['durationMs'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30),
    completed: json['completed'] == true,
    updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
    episodeCount: (json['episodeCount'] as num?)?.toInt() ?? 0,
  );

  /// The series the progress belongs to.
  final String seriesId;

  /// The series' name when it was watched.
  final String title;

  /// The series' cover when it was watched.
  final String cover;

  /// The 1-based episode last watched.
  final int episodeIndex;

  /// That episode's vid.
  final String episodeVid;

  /// Where playback stood, in milliseconds.
  final int positionMs;

  /// The episode's length, in milliseconds.
  final int durationMs;

  /// Whether the series was finished.
  final bool completed;

  /// When the row was last touched.
  final int updatedAt;

  /// The series' episode count when it was watched.
  final int episodeCount;

  /// Serializes for storage.
  Map<String, Object?> toJson() => {
    'seriesId': seriesId,
    'title': title,
    'cover': cover,
    'episodeIndex': episodeIndex,
    'episodeVid': episodeVid,
    'positionMs': positionMs,
    'durationMs': durationMs,
    'completed': completed,
    'updatedAt': updatedAt,
    'episodeCount': episodeCount,
  };

  /// The row's share watched, 0..1, for a progress bar.
  double get fraction => durationMs <= 0 ? 0 : (positionMs / durationMs).clamp(0.0, 1.0);
}

/// What the last update check found for one favorite: how many episodes the
/// series has now, how many the viewer had when the shelf line was drawn,
/// and when it was read.
@immutable
final class HongguoFavoriteUpdate {
  /// Creates the record.
  const HongguoFavoriteUpdate({required this.total, required this.seen, required this.checkedAt});

  /// Reads the stored record.
  factory HongguoFavoriteUpdate.fromJson(Map<String, Object?> json) => HongguoFavoriteUpdate(
    total: (json['total'] as num?)?.toInt() ?? 0,
    seen: (json['seen'] as num?)?.toInt() ?? 0,
    checkedAt: (json['checkedAt'] as num?)?.toInt() ?? 0,
  );

  /// The series' episode count as the platform answers it now.
  final int total;

  /// The count the shelf held when the series was favorited.
  final int seen;

  /// When the check ran.
  final int checkedAt;

  /// How many episodes the series gained since the shelf line was drawn.
  int get added => (total - seen).clamp(0, total);

  /// Serializes for storage.
  Map<String, Object?> toJson() => {'total': total, 'seen': seen, 'checkedAt': checkedAt};
}

/// The viewer's own shelves: the local favorites and the watch history,
/// kept on this machine only — the reference's rule.
@immutable
final class HongguoLibraryState {
  /// Creates the state.
  const HongguoLibraryState({
    this.favorites = const [],
    this.history = const [],
    this.updates = const {},
    this.checking = false,
    this.checksDone = 0,
    this.checksTotal = 0,
    this.checkFailures = 0,
    this.checkError,
  });

  /// The favorited series, newest first.
  final List<HongguoSeries> favorites;

  /// The watch history, most recent first.
  final List<HongguoWatchProgress> history;

  /// What the last update check found, by series.
  final Map<String, HongguoFavoriteUpdate> updates;

  /// Whether an update check is running.
  final bool checking;

  /// How many favorites the running check has read, and how many it holds.
  final int checksDone;
  final int checksTotal;

  /// How many of those reads failed.
  final int checkFailures;

  /// Why the last check stopped early, when it did.
  final String? checkError;

  /// Whether [seriesId] is favorited.
  bool isFavorite(String seriesId) => favorites.any((series) => series.seriesId == seriesId);

  /// How many episodes the whole shelf gained since each series was last
  /// read — the number the rail's badge shows.
  int get addedCount => updates.values.fold(0, (sum, row) => sum + row.added);

  /// The series' progress row, when one exists.
  HongguoWatchProgress? progressOf(String seriesId) {
    for (final row in history) {
      if (row.seriesId == seriesId) return row;
    }
    return null;
  }

  /// The state with the named parts replaced.
  HongguoLibraryState copyWith({
    List<HongguoSeries>? favorites,
    List<HongguoWatchProgress>? history,
    Map<String, HongguoFavoriteUpdate>? updates,
    bool? checking,
    int? checksDone,
    int? checksTotal,
    int? checkFailures,
    String? checkError,
  }) => HongguoLibraryState(
    favorites: favorites ?? this.favorites,
    history: history ?? this.history,
    updates: updates ?? this.updates,
    checking: checking ?? this.checking,
    checksDone: checksDone ?? this.checksDone,
    checksTotal: checksTotal ?? this.checksTotal,
    checkFailures: checkFailures ?? this.checkFailures,
    checkError: checkError ?? this.checkError,
  );
}

const String _kFavoritesKey = 'hongguo.library.favorites';
const String _kHistoryKey = 'hongguo.library.history';
const String _kUpdatesKey = 'hongguo.library.favoriteUpdates';

/// Owns the local shelves, writing through to storage on every change.
final class HongguoLibraryController extends Notifier<HongguoLibraryState> {
  /// How often one favorite may be re-read, and how many failures in a row
  /// stop the walk — the reference's numbers.
  static const Duration _checkTtl = Duration(hours: 1);
  static const int _maxConsecutiveFailures = 3;

  @override
  HongguoLibraryState build() =>
      HongguoLibraryState(favorites: _readFavorites(), history: _readHistory(), updates: _readUpdates());

  /// A corrupt row drops itself, not the whole shelf: one mis-typed field
  /// must not read as a wiped favorites list.
  static List<HongguoSeries> _readFavorites() {
    final String? raw;
    try {
      raw = StoragePrefs.getString(_kFavoritesKey);
    } on Object {
      // A closed store keeps the shelf empty for this run; the boot promises
      // browsing without storage, and the module's other readers fall back
      // the same way.
      return const [];
    }
    if (raw == null || raw.isEmpty) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on Object {
      return const [];
    }
    if (decoded is! List<Object?>) return const [];
    final series = <HongguoSeries>[];
    for (final row in decoded.take(500)) {
      if (row is! Map<String, Object?>) continue;
      try {
        final parsed = HongguoSeries(
          seriesId: row['seriesId'] is String ? row['seriesId']! as String : '',
          title: row['title'] is String ? row['title']! as String : '',
          cover: row['cover'] is String ? row['cover']! as String : '',
          intro: row['intro'] is String ? row['intro']! as String : '',
          episodeCount: row['episodeCount'] is num ? (row['episodeCount']! as num).toInt() : 0,
        );
        if (parsed.seriesId.isNotEmpty) series.add(parsed);
      } on Object {
        // The row is skipped.
      }
    }
    return series;
  }

  static List<HongguoWatchProgress> _readHistory() {
    final String? raw;
    try {
      raw = StoragePrefs.getString(_kHistoryKey);
    } on Object {
      // A closed store keeps the history empty for this run.
      return const [];
    }
    if (raw == null || raw.isEmpty) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on Object {
      return const [];
    }
    if (decoded is! List<Object?>) return const [];
    final rows = <HongguoWatchProgress>[];
    for (final row in decoded.take(200)) {
      if (row is! Map<String, Object?>) continue;
      try {
        final parsed = HongguoWatchProgress.fromJson(row);
        if (parsed.seriesId.isNotEmpty) rows.add(parsed);
      } on Object {
        // The row is skipped.
      }
    }
    return rows..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  static Map<String, HongguoFavoriteUpdate> _readUpdates() {
    final String? raw;
    try {
      raw = StoragePrefs.getString(_kUpdatesKey);
    } on Object {
      // A closed store keeps the badges empty for this run.
      return const {};
    }
    if (raw == null || raw.isEmpty) return const {};
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on Object {
      return const {};
    }
    if (decoded is! Map<String, Object?>) return const {};
    final updates = <String, HongguoFavoriteUpdate>{};
    for (final entry in decoded.entries.take(500)) {
      if (entry.value is! Map<String, Object?>) continue;
      try {
        updates[entry.key] = HongguoFavoriteUpdate.fromJson(entry.value! as Map<String, Object?>);
      } on Object {
        // The row is skipped.
      }
    }
    return updates;
  }

  /// Writes back only the shelves a change touched: the playback walk lands
  /// here every few seconds through [saveProgress], and rewriting the
  /// favorites and updates keys it never touched each time was encode-and-
  /// disk work with nothing to show for it.
  void _persist({bool favorites = true, bool history = true, bool updates = true}) {
    try {
      if (favorites) {
        unawaited(
          StoragePrefs.setString(
            _kFavoritesKey,
            jsonEncode([
              for (final series in state.favorites)
                {
                  'seriesId': series.seriesId,
                  'title': series.title,
                  'cover': series.cover,
                  'intro': series.intro,
                  'episodeCount': series.episodeCount,
                },
            ]),
          ).catchError(_spoken),
        );
      }
      if (history) {
        unawaited(
          StoragePrefs.setString(
            _kHistoryKey,
            jsonEncode([for (final row in state.history) row.toJson()]),
          ).catchError(_spoken),
        );
      }
      if (updates) {
        unawaited(
          StoragePrefs.setString(
            _kUpdatesKey,
            jsonEncode({for (final entry in state.updates.entries) entry.key: entry.value.toJson()}),
          ).catchError(_spoken),
        );
      }
    } on Object {
      // A closed store loses the shelves; the next change retries.
    }
  }

  /// The write's failure speaks (the download queue's persist keeps the same
  /// line): the shelves are the viewer's own history, and a silent loss
  /// would read as the walk forgetting.
  static Future<bool> _spoken(Object error) {
    appLog.forCategory('hongguo.library').warning('a shelf failed to persist', fields: {'error': '$error'});
    return Future<bool>.syncValue(false);
  }

  /// Adds or removes [series] on the local shelf; answers whether it ended
  /// favorited.
  bool toggleFavorite(HongguoSeries series) {
    final added = !state.isFavorite(series.seriesId);
    final favorites = added
        ? [series, ...state.favorites].take(500).toList()
        : [
            for (final kept in state.favorites)
              if (kept.seriesId != series.seriesId) kept,
          ];
    // A series that leaves the shelf leaves its update row behind — the
    // reference drops it with the favorite.
    final updates = added
        ? state.updates
        : {
            for (final entry in state.updates.entries)
              if (entry.key != series.seriesId) entry.key: entry.value,
          };
    state = state.copyWith(favorites: favorites, updates: updates);
    _persist(history: false);
    return added;
  }

  /// Drops the selected series from the local shelf — the batch manage's
  /// own verb, one write for the whole tick.
  void removeFavorites(Iterable<String> ids) {
    final dropped = ids.toSet();
    if (dropped.isEmpty) return;
    final favorites = [
      for (final kept in state.favorites)
        if (!dropped.contains(kept.seriesId)) kept,
    ];
    // A series that leaves the shelf leaves its update row behind, the way
    // a single untoggle drops it.
    final updates = {
      for (final entry in state.updates.entries)
        if (!dropped.contains(entry.key)) entry.key: entry.value,
    };
    state = state.copyWith(favorites: favorites, updates: updates);
    _persist(history: false);
  }

  /// Acknowledges what a check found when the viewer opens the series: the
  /// shelf's `新增 N 集` line stops at the count read.
  void acknowledgeUpdates(String seriesId) {
    final row = state.updates[seriesId];
    if (row == null || row.added == 0) return;
    final updates = Map<String, HongguoFavoriteUpdate>.of(state.updates);
    updates[seriesId] = HongguoFavoriteUpdate(total: row.total, seen: row.total, checkedAt: row.checkedAt);
    state = state.copyWith(updates: updates);
    _persist(favorites: false, history: false);
  }

  /// Records [progress], moving the series to the history's head. An
  /// identical paused checkpoint does not rewrite the row.
  void saveProgress(HongguoWatchProgress progress) {
    final previous = state.progressOf(progress.seriesId);
    if (previous != null &&
        previous.episodeVid == progress.episodeVid &&
        previous.positionMs == progress.positionMs &&
        previous.completed == progress.completed) {
      return;
    }
    final history = ([progress, ...state.history.where((row) => row.seriesId != progress.seriesId)].take(200).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)));
    state = state.copyWith(history: history);
    _persist(favorites: false, updates: false);
  }

  /// Forgets one series' progress; its favorite, if any, stays.
  void removeHistory(String seriesId) => removeHistoryRows([seriesId]);

  /// Forgets [ids]' progress in one write; their favorites stay.
  void removeHistoryRows(Iterable<String> ids) {
    final drop = ids.toSet();
    if (drop.isEmpty) return;
    state = state.copyWith(
      history: [
        for (final row in state.history)
          if (!drop.contains(row.seriesId)) row,
      ],
    );
    _persist(favorites: false, updates: false);
  }

  /// Clears the whole history.
  void clearHistory() {
    state = state.copyWith(history: const []);
    _persist(favorites: false, updates: false);
  }

  /// Reads the favorited series' episode counts, one at a time, so the shelf
  /// can say what a series grew by. Only the ones not read in the last hour
  /// are asked; [force] asks them all. Three failures in a row stop the walk
  /// rather than keep the viewer waiting on a network that is not answering.
  Future<void> checkUpdates({bool force = false}) async {
    if (state.checking) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final due = [
      for (final series in state.favorites)
        if (force || now - (state.updates[series.seriesId]?.checkedAt ?? 0) > _checkTtl.inMilliseconds) series,
    ];
    if (due.isEmpty) return;
    state = HongguoLibraryState(
      favorites: state.favorites,
      history: state.history,
      updates: state.updates,
      checking: true,
      checksTotal: due.length,
    );
    var done = 0;
    var failures = 0;
    var consecutive = 0;
    String? error;
    final client = ref.read(hongguoClientProvider);
    for (final series in due) {
      // A favorite walk is one network round trip a row; a container torn
      // down mid-walk must not keep writing rows after it (the downloads
      // walker's UnmountedRefException note runs the same gate).
      if (!ref.mounted) return;
      int? total;
      try {
        total = (await client.detail(series.seriesId)).meta.episodeCount;
        consecutive = 0;
      } on Object catch (failure) {
        failures++;
        consecutive++;
        error = hongguoFailureText(failure);
      }
      // Each row merges into the freshest map rather than a walk-start
      // snapshot: an acknowledge made mid-walk (opening the series zeroes
      // its badge) must survive the next row write. The `detail` await is
      // where the container can die, so the gate runs again below it —
      // the loop-top check alone does not cover these writes.
      if (!ref.mounted) return;
      var updates = state.updates;
      if (total != null && total > 0) {
        updates = {
          ...updates,
          series.seriesId: HongguoFavoriteUpdate(total: total, seen: series.episodeCount, checkedAt: now),
        };
      }
      done++;
      state = state.copyWith(updates: _keptUpdates(updates), checksDone: done, checkFailures: failures);
      if (error != null) state = state.copyWith(checkError: error);
      if (consecutive >= _maxConsecutiveFailures) break;
    }
    // The walk's own summary replaces its running state; a walk that ended
    // clean must not keep a failure line from a favorite it recovered from.
    if (!ref.mounted) return;
    state = HongguoLibraryState(
      favorites: state.favorites,
      history: state.history,
      updates: _keptUpdates(state.updates),
      checksDone: done,
      checksTotal: due.length,
      checkFailures: failures,
      checkError: failures == 0 ? null : state.checkError,
    );
    _persist(favorites: false, history: false);
  }

  /// The walk's snapshot minus the rows of favorites the viewer removed
  /// while it ran: the snapshot predates those removals, and writing it
  /// back would put the removed rows straight back.
  Map<String, HongguoFavoriteUpdate> _keptUpdates(Map<String, HongguoFavoriteUpdate> updates) {
    final kept = {for (final series in state.favorites) series.seriesId};
    return {
      for (final entry in updates.entries)
        if (kept.contains(entry.key)) entry.key: entry.value,
    };
  }
}

/// The viewer's local shelves.
final hongguoLibraryProvider = NotifierProvider<HongguoLibraryController, HongguoLibraryState>(
  HongguoLibraryController.new,
);
