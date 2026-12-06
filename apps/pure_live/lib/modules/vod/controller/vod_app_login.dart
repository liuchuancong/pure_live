import 'dart:async' show unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:live_vod/live_vod.dart' show BilibiliAppClient, TvLoginResult;

/// The app interface's sign-in: the access token the gRPC channel speaks and
/// the device id it was issued to. Null until the viewer scans the TV QR.
typedef VodAppSession = ({String accessKey, String deviceId, int mid});

const String _accessKeyPref = 'vod.app.accessKey';
const String _deviceIdPref = 'vod.app.deviceId';
const String _midPref = 'vod.app.mid';

/// Owns the app sign-in.
final class VodAppLoginController extends Notifier<VodAppSession?> {
  @override
  VodAppSession? build() {
    try {
      final accessKey = (StoragePrefs.getString(_accessKeyPref) ?? '').trim();
      final deviceId = (StoragePrefs.getString(_deviceIdPref) ?? '').trim();
      final mid = StoragePrefs.getInt(_midPref) ?? 0;
      if (accessKey.isEmpty || deviceId.isEmpty) return null;
      return (accessKey: accessKey, deviceId: deviceId, mid: mid);
    } on Object {
      return null;
    }
  }

  /// Keeps a confirmed sign-in. A failing write throws: the sign-in dialog
  /// owns the recovery (speak the failure, step back to the code) — a
  /// swallowed error here would toast a success the store never kept.
  Future<void> save(TvLoginResult result, {required String deviceId}) async {
    final previous = state;
    state = (accessKey: result.accessToken, deviceId: deviceId, mid: result.mid);
    try {
      await StoragePrefs.setPrefs({_accessKeyPref: result.accessToken, _deviceIdPref: deviceId, _midPref: result.mid});
    } on Object {
      // The session the store refused must not stay in memory: the dialog's
      // recovery steps back to the code and never calls [clear], so a
      // session the next start will not have cannot answer as signed-in in
      // this one.
      state = previous;
      rethrow;
    }
  }

  /// Forgets the sign-in.
  Future<void> clear() async {
    state = null;
    // Every key gets its own ask: one refusal must not skip the rest, or the
    // session `build` reassembles from the survivors comes back from the
    // dead at the next start — logged out here, signed in again there.
    for (final key in [_accessKeyPref, _deviceIdPref, _midPref]) {
      try {
        await StoragePrefs.remove(key);
      } on Object {
        // A closed store keeps the rows; the session is gone anyway.
      }
    }
  }
}

/// The app sign-in, when one exists.
final vodAppSessionProvider = NotifierProvider<VodAppLoginController, VodAppSession?>(VodAppLoginController.new);

/// The app playback client, alive while a sign-in exists.
final vodAppClientProvider = Provider<BilibiliAppClient?>((ref) {
  final session = ref.watch(vodAppSessionProvider);
  if (session == null) return null;
  final client = BilibiliAppClient(accessKey: session.accessKey, buvid: session.deviceId);
  ref.onDispose(() => unawaited(client.close()));
  return client;
});
