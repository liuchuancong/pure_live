// The sound table must answer a leaving page's dispose without refusing:
// Riverpod refuses provider writes while the widget tree is building or
// finalizing, and a release that throws there cuts the page's own engine
// stop off — the playing-after-exit leak. The write lands in a microtask
// instead, and this pins that contract: the release defers, and an owner
// never claimed leaves the table alone.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/app/providers/player/audio_arbiter.dart';

void main() {
  const owner = AudioOwner(AudioOwnerKind.vod, 'probe');

  test('a release defers its write, and the entry leaves in a microtask', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(audioArbiterProvider.notifier);

    await notifier.claim(owner, () async {});
    expect(container.read(audioArbiterProvider), contains(owner));

    notifier.release(owner);
    // The table still holds the entry until the microtask lands it — the
    // write was deferred, not lost.
    expect(container.read(audioArbiterProvider), contains(owner));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(audioArbiterProvider), isNot(contains(owner)));
  });

  test('a release of an owner never claimed stays silent', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(audioArbiterProvider.notifier).release(owner);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(audioArbiterProvider), isEmpty);
  });
}
