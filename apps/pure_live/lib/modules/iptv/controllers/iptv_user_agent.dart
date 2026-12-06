import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

/// The reference's `customIptvUserAgent`: one User-Agent for IPTV downloads
/// and playback requests. Empty uses the app's normal client identity.
const String kIptvUserAgentKey = 'iptv.userAgent';

/// Owns that override. Persists under [kIptvUserAgentKey]; an empty value
/// removes the key so a fresh install and a cleared field are the same.
///
/// The field follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would stamp the old
/// agent back on the next edit.
final class IptvUserAgentController extends Notifier<String> {
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  @override
  String build() {
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(kIptvUserAgentKey)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (!ref.mounted) return;
          try {
            state = StoragePrefs.getString(kIptvUserAgentKey)?.trim() ?? '';
          } on Object {
            // Keep the last read; the next edit re-reads the store anyway.
          }
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the field on its last read; the
        // next edit writes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    try {
      return StoragePrefs.getString(kIptvUserAgentKey)?.trim() ?? '';
    } on Object {
      return '';
    }
  }

  /// Stores [value] trimmed; whitespace alone clears the override.
  Future<void> set(String value) async {
    final next = value.trim();
    state = next;
    try {
      if (next.isEmpty) {
        await StoragePrefs.remove(kIptvUserAgentKey);
      } else {
        await StoragePrefs.setString(kIptvUserAgentKey, next);
      }
    } on Object {
      // The choice is a preference; a closed store loses it.
    }
  }
}

/// The custom IPTV User-Agent, or empty when the app default is used.
final iptvUserAgentProvider = NotifierProvider<IptvUserAgentController, String>(IptvUserAgentController.new);

/// The header value to send, or null when the viewer left the field empty.
/// The value rides every request's headers verbatim, and the adapters refuse
/// a header it cannot carry only at send time — a pasted line break or a
/// non-ASCII byte would then fail every playlist/guide download and every
/// playback with an opaque error until the field is cleared by hand. What a
/// header cannot carry is dropped here, so a stray paste degrades to its
/// usable ASCII spine instead of taking the module's networking down.
String? normalizedIptvUserAgent(String value) {
  final agent = String.fromCharCodes(value.runes.where((code) => code >= 0x20 && code <= 0x7E)).trim();
  return agent.isEmpty ? null : agent;
}

/// Adds the custom User-Agent to [headers] unless the entry already carries
/// one (the playlist line's own header wins, as in the reference).
Map<String, String> iptvHeadersWithUserAgent(Map<String, String> headers, String userAgent) {
  final agent = normalizedIptvUserAgent(userAgent);
  if (agent == null) return headers;
  if (headers.keys.any((key) => key.toLowerCase() == 'user-agent')) return headers;
  return {...headers, 'user-agent': agent};
}
