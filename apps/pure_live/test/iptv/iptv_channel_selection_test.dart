import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/modules/iptv/controllers/iptv_channel_selection.dart';

void main() {
  late ProviderContainer container;
  late IptvChannelSelectionController controller;

  setUp(() {
    container = ProviderContainer();
    controller = container.read(iptvChannelSelectionProvider.notifier);
  });

  tearDown(() => container.dispose());

  test('a play request is consumed without losing channel identity', () {
    controller.select('channel-a', play: true);
    expect(container.read(iptvChannelSelectionProvider), (channelId: 'channel-a', play: true));

    controller.clearPlayRequest();

    expect(container.read(iptvChannelSelectionProvider), (channelId: 'channel-a', play: false));
  });

  test('active page-independent consumers keep receiving selection updates', () {
    final observed = <String?>[];
    final subscription = container.listen(iptvChannelSelectionProvider, (_, next) => observed.add(next.channelId));
    addTearDown(subscription.close);

    controller.select('channel-a', play: true);
    expect(container.read(iptvChannelSelectionProvider).play, isTrue);
    controller.clearPlayRequest();

    expect(observed, ['channel-a', 'channel-a']);
    expect(container.read(iptvChannelSelectionProvider), (channelId: 'channel-a', play: false));
  });

  test('a deleted channel clears both identity and pending playback', () {
    controller.select('missing', play: true);
    expect(container.read(iptvChannelSelectionProvider).channelId, 'missing');

    controller.clearIfMissing((id) => id == 'channel-a');

    expect(container.read(iptvChannelSelectionProvider), (channelId: null, play: false));
  });

  test('an existing channel survives a library refresh', () {
    controller.select('channel-a', play: true);
    expect(container.read(iptvChannelSelectionProvider).play, isTrue);
    controller.clearPlayRequest();
    expect(container.read(iptvChannelSelectionProvider).play, isFalse);

    controller.clearIfMissing((id) => id == 'channel-a');

    expect(container.read(iptvChannelSelectionProvider), (channelId: 'channel-a', play: false));
  });

  test('selecting another channel explicitly requests playback', () {
    controller.select('channel-a');
    expect(container.read(iptvChannelSelectionProvider).channelId, 'channel-a');
    controller.select('channel-b', play: true);

    expect(controller.playRequested(), isTrue);
    expect(container.read(iptvChannelSelectionProvider).channelId, 'channel-b');
  });
}
