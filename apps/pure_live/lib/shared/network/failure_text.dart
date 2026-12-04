/// The one user-facing line a network-layer failure shows: the shared
/// transport's breakdown kinds and the sites' rate limit have words of their
/// own, and everything else keeps the wording the layer that raised it
/// already wrote for a viewer.
library;

import 'package:live_net/live_net.dart' show ConnectFailure, ProtocolFailure, TimeoutFailure, TlsFailure;
import 'package:live_sites/live_sites.dart' show LiveSiteRateLimitError;
import 'package:live_vod/live_vod.dart' show VodFailure;
import 'package:pure_live/l10n/translations.dart';

/// The line [error] shows a viewer: a typed kind reads as its word, an
/// expected failure keeps its own message, anything else falls through as
/// text (a cancellation surfacing here is a bug worth its diagnostic line).
String networkFailureText(Object error) => switch (error) {
  TimeoutFailure() => t.common.networkTimeout,
  ConnectFailure() => t.common.networkUnreachable,
  TlsFailure() => t.common.networkSecure,
  ProtocolFailure() => t.common.networkFailed,
  LiveSiteRateLimitError() => t.common.networkRateLimited,
  _ => '$error',
};

/// The line a vod-source failure shows a viewer. The source's own verdict
/// ([VodFailure.message], often the platform's answer quoted in its words)
/// keeps its message instead of the `VodFailure(...)` wrapper its
/// `toString` wears; every other kind reads as its [networkFailureText]
/// sentence.
String vodFailureText(Object? error) => switch (error) {
  null => '',
  VodFailure(:final message) => message,
  _ => networkFailureText(error),
};

/// The line a stored download-task error shows a viewer. The queue's stable
/// shapes (a status the source refused, a part file the system would not
/// write, the source's own separated-stream verdict) read as sentences; a
/// verdict keeps its words; anything else keeps the raw line the details
/// pane also shows, so a bug report still carries the diagnostic.
String downloadFailureText(String? raw) {
  final line = raw?.trim() ?? '';
  if (line.isEmpty) return '';
  if (line == 'the download source separated video and audio') return t.vod.downloadSourceSeparated;
  if (line.startsWith('FileSystemException')) return t.common.downloadFileFailed;
  if (RegExp(r'\bHTTP \d+\b').hasMatch(line)) return t.common.networkFailed;
  return line;
}
