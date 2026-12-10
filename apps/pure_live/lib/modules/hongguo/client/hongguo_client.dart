// The station's link to the official service: the client the feeds ask, the
// decrypting proxy the player drinks from, and the rendition choice between
// them. Signing, the device identity and the CDN decryption all happen
// in-process — no companion service, no external signer.
import 'package:live_net/live_net.dart' show ClientProfile;

import 'package:pure_live/app/app.dart' show networkFactoryProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/hongguo/decoder/hongguo_decoder.dart' show hongguoDecoderKey;
import 'package:pure_live/modules/hongguo/official/hongguo_device.dart' show HongguoDeviceException;
import 'package:pure_live/modules/hongguo/official/hongguo_official.dart'
    show HongguoOfficialClient, HongguoOfficialFailure, HongguoRendition;
import 'package:pure_live/modules/hongguo/official/hongguo_proxy.dart' show HongguoProxyFailure, HongguoStreamProxy;
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_client.g.dart';

/// The official client the station's feeds ask.
@Riverpod(keepAlive: true)
HongguoOfficialClient hongguoClient(Ref ref) {
  return HongguoOfficialClient(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
}

/// The local decrypting proxy the player's episodes stream through.
@Riverpod(keepAlive: true)
HongguoStreamProxy hongguoStreamProxy(Ref ref) {
  final proxy = HongguoStreamProxy(http: ref.watch(networkFactoryProvider).create(profile: ClientProfile.api));
  ref.onDispose(proxy.close);
  return proxy;
}

/// One of the station's failures, whatever layer raised it.
String hongguoFailureText(Object error) => switch (error) {
  HongguoOfficialFailure() => error.message,
  HongguoDeviceException() => error.message,
  HongguoProxyFailure() => error.message,
  // The transport's own kinds (timeout, connect, TLS, protocol) read as the
  // shared sentences; anything else keeps the layer's own words (the room
  // and music controllers route their residue through the same text layer).
  _ => networkFailureText(error),
};

/// The best rendition at or below [maxHeight] — h264 preferred, the
/// reference's TV-tested rule; the closest tier below when none fits, the
/// lowest tier otherwise. A rendition this machine already failed to decode
/// is passed over even when the platform claims it (the reference's learned
/// lessons outrank the platform's probe).
HongguoRendition hongguoPickRendition(
  List<HongguoRendition> ladder,
  int maxHeight, {
  Set<String> learnedFailures = const {},
}) {
  const avc = {'h264', 'avc', 'avc1', 'avc3'};
  int score(HongguoRendition rendition) => rendition.quality * 2 + (avc.contains(rendition.codec) ? 1 : 0);
  bool failed(HongguoRendition rendition) =>
      learnedFailures.contains(hongguoDecoderKey(rendition.codec, rendition.width, rendition.height));
  List<HongguoRendition> usable(List<HongguoRendition> tiers) {
    final trusted = [
      for (final r in tiers)
        if (!failed(r)) r,
    ];
    return trusted.isEmpty ? tiers : trusted;
  }

  final fitting = usable([
    for (final r in ladder)
      if (r.quality >= 1 && r.quality <= maxHeight) r,
  ]);
  if (fitting.isNotEmpty) {
    fitting.sort((a, b) => score(b).compareTo(score(a)));
    return fitting.first;
  }
  final unbounded = usable([
    for (final r in ladder)
      if (r.quality <= 0) r,
  ]);
  if (unbounded.isNotEmpty) {
    unbounded.sort((a, b) => score(b).compareTo(score(a)));
    return unbounded.first;
  }
  final rest = usable(ladder);
  if (rest.isEmpty) {
    // An empty ladder is a real input — the preview's own pick guards it the
    // same way — and `reduce` would die as `Bad state: No element`, a line a
    // download row or the player would wear. The typed failure reads as a
    // sentence through hongguoFailureText instead.
    throw HongguoOfficialFailure(t.hongguo.renditionNone);
  }
  return rest.reduce((a, b) => score(a) <= score(b) ? a : b);
}

/// The next tier below [current] within [maxHeight], or null when there is
/// none — what a decode failure downgrades to.
HongguoRendition? hongguoLowerRendition(
  List<HongguoRendition> ladder,
  HongguoRendition current,
  int maxHeight, {
  Set<String> learnedFailures = const {},
}) {
  final fitting = [
    for (final r in ladder)
      if (r.quality >= 1 && r.quality <= maxHeight && r.quality < current.quality) r,
  ]..sort((a, b) => b.quality.compareTo(a.quality));
  for (final rendition in fitting) {
    if (!learnedFailures.contains(hongguoDecoderKey(rendition.codec, rendition.width, rendition.height))) {
      return rendition;
    }
  }
  return null;
}
