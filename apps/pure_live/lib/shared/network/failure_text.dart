/// The one user-facing line a network-layer failure shows: the shared
/// transport's breakdown kinds and the sites' rate limit have words of their
/// own, and everything else keeps the wording the layer that raised it
/// already wrote for a viewer.
library;

import 'dart:async' show TimeoutException;

import 'package:live_net/live_net.dart' show ConnectFailure, ProtocolFailure, TimeoutFailure, TlsFailure;
import 'package:live_sites/live_sites.dart' show LiveSiteRateLimitError;
import 'package:live_vod/live_vod.dart' show VodFailure;
import 'package:media_core/media_core.dart' show PlayerAdapterOpenException;
import 'package:pure_live/l10n/translations.dart';

/// The verdicts a playback controller records in its own words — the word is
/// the contract the text layer reads, not the class it rides on. A viewer
/// reads a sentence of their own for these; a bug report still carries the
/// exact code.
const String kVodFailureNoRendition = 'the video keeps no permitted rendition';
const String kVodFailureRenditionGone = 'the rendition the viewer held is no longer offered';
const String kVodFailureVideoReplaced = 'the video was replaced while its walk was out';
const String kVodSeekRecoveryStuck = 'The seek recovery was not acknowledged';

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
/// `toString` wears; the controllers' stable verdicts read as sentences of
/// their own; an engine that would not open the video is an expected
/// failure too and reads in the app's words (its normalized error names a
/// code and the platform's raw answer, which the log keeps and the picture
/// does not need); every other kind reads as its [networkFailureText]
/// sentence.
String vodFailureText(Object? error) => switch (error) {
  null => '',
  VodFailure(message: kVodFailureNoRendition) => t.player.renditionNone,
  VodFailure(message: kVodFailureRenditionGone) => t.player.renditionGone,
  VodFailure(message: kVodFailureVideoReplaced) => t.player.videoReplaced,
  TimeoutException(message: kVodSeekRecoveryStuck) => t.player.seekRecoveryStuck,
  PlayerAdapterOpenException() => t.vod.openFailed,
  VodFailure(:final message) => message,
  _ => networkFailureText(error),
};

/// The line a refused like, coin, save, share or comment write shows. The
/// station numbers its refusals; the ones a viewer can act on — too few
/// coins, a daily limit, a closed floor, a too-eager keyboard — read as
/// sentences of their own, and everything else keeps [vodFailureText]
/// (which quotes the station's own message for a [VodFailure]).
String vodActionFailureText(Object? error) {
  final line = switch (error) {
    VodFailure(code: -352) => t.vod.actionRiskControl,
    VodFailure(code: -101) => t.vod.actionNeedLogin,
    VodFailure(code: -104) => t.vod.coinNotEnough,
    VodFailure(code: 34002) => t.vod.coinOwnVideo,
    VodFailure(code: 34003) => t.vod.coinInvalidCount,
    VodFailure(code: 34004) => t.vod.coinTooFast,
    VodFailure(code: 34005) => t.vod.coinDailyLimit,
    VodFailure(code: 11201 || 11202 || 11203) => t.vod.favFolderLimit,
    VodFailure(code: 12002 || 12052) => t.vod.commentClosed,
    VodFailure(code: 12015) => t.vod.commentCaptcha,
    VodFailure(code: 12016) => t.vod.commentSensitive,
    VodFailure(code: 12025) => t.vod.commentTooLong,
    VodFailure(code: 12035) => t.vod.commentBlacklisted,
    VodFailure(code: 12051) => t.vod.commentDuplicate,
    VodFailure(code: -509) => t.vod.commentTooFrequent,
    VodFailure(code: 12045) => t.vod.commentPurchaseRequired,
    _ => null,
  };
  return line ?? vodFailureText(error);
}

/// The line a stored download-task error shows a viewer. The queue's stable
/// shapes (a status the source refused, a part file the system would not
/// write, the source's own separated-stream verdict) read as sentences; a
/// verdict keeps its words; anything else keeps the raw line the details
/// pane also shows, so a bug report still carries the diagnostic.
String downloadFailureText(String? raw) {
  final line = raw?.trim() ?? '';
  if (line.isEmpty) return '';
  if (line == 'the download source separated video and audio') return t.vod.downloadSourceSeparated;
  // The station's own "nothing there" (-404's words) coming out of the
  // download door: charging-exclusive and region-locked titles answer the
  // play fetch with it, and the raw words read like the app broke — the
  // queue's row says what the wall is instead.
  if (line.contains('啥都木')) return t.vod.downloadRefused;
  if (line.startsWith('FileSystemException')) return t.common.downloadFileFailed;
  if (RegExp(r'\bHTTP \d+\b').hasMatch(line)) return t.common.networkFailed;
  // A polite early close reads as the transport dropping the transfer
  // mid-way, not as the diagnostic byte counts the details pane keeps. The
  // short stream and the range verifier's refusals are the same transport
  // class (an `HttpException: ` line wears its words) — the queue's row
  // carries the sentence, the details pane keeps the diagnostic.
  if (line.startsWith('transfer ended at ')) return t.common.networkFailed;
  if (line.contains('the stream ended ')) return t.common.networkFailed;
  if (line.contains('invalid download range response')) return t.common.networkFailed;
  if (line.contains('download produced no response')) return t.common.networkFailed;
  return line;
}
