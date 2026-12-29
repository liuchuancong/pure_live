import 'dart:async' show unawaited;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:pure_live/modules/hongguo/settings/hongguo_home_prefs.dart' show hongguoDefaultSpeedProvider;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_session_prefs.g.dart';

/// Whether an ended episode rolls into the next one on its own. Persisted as
/// one single-purpose switch under the module's own preferences namespace.
const String kHongguoAutoPlayNextPrefsKey = 'hongguo.autoPlayNext';

@Riverpod(keepAlive: true, name: 'hongguoAutoPlayNextProvider')
final class HongguoAutoPlayNextController extends _$HongguoAutoPlayNextController {
  @override
  bool build() {
    try {
      return StoragePrefs.getBool(kHongguoAutoPlayNextPrefsKey) ?? true;
    } on Object {
      return true;
    }
  }

  Future<void> set({required bool value}) async {
    state = value;
    try {
      unawaited(StoragePrefs.setBool(kHongguoAutoPlayNextPrefsKey, value).catchError((Object _) => false));
    } on Object {
      // A closed preference store loses the toggle; this session keeps it.
    }
  }
}

/// The viewer's playback rate for this run of the app: kept in session memory
/// (not written to disk settings), so reopening the player restores the last
/// speed they picked and the Dock button keeps showing it. It starts from the
/// stored default every time, and follows a new default the moment one is set.
@Riverpod(keepAlive: true, name: 'hongguoSessionSpeedProvider')
final class HongguoSessionSpeedController extends _$HongguoSessionSpeedController {
  @override
  double build() => ref.watch(hongguoDefaultSpeedProvider);

  void set(double speed) {
    if (speed <= 0 || !speed.isFinite) return;
    state = speed;
  }
}

/// Series ids whose `reserve` (`op_type: 1`) write was accepted by the
/// platform but not yet confirmed by a read of the account reservation list.
@Riverpod(keepAlive: true, name: 'hongguoSubmittedReservationsProvider')
final class HongguoSubmittedReservationsController extends _$HongguoSubmittedReservationsController {
  final Set<String> _inFlight = {};

  @override
  Set<String> build() => const {};

  /// Starts a single-flight reserve walk for the id; callers check
  /// `isInFlight` before `begin` so double taps never post twice.
  void begin(String seriesId) {
    _inFlight.add(seriesId);
  }

  bool isInFlight(String seriesId) => _inFlight.contains(seriesId);

  /// Marks a posted reservation as pending list read-back.
  void markPosted(String seriesId) {
    _inFlight.remove(seriesId);
    state = {...state, seriesId};
  }

  /// Ends a flight that did not post.
  void endFlight(String seriesId) {
    _inFlight.remove(seriesId);
  }

  /// Drops ids confirmed present in the refreshed reservation list.
  void reconcile(Iterable<String> confirmedIds) {
    final confirmed = confirmedIds.toSet();
    if (state.isEmpty) return;
    final next = {
      for (final id in state)
        if (!confirmed.contains(id)) id,
    };
    if (next.length != state.length) state = next;
  }

  void clear() {
    _inFlight.clear();
    state = const {};
  }
}
