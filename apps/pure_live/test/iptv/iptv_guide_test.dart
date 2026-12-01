import 'package:flutter_test/flutter_test.dart';
import 'package:live_iptv/live_iptv.dart';
import 'package:pure_live/modules/iptv/views/iptv_guide_panel.dart' show catchupUrlOf;

void main() {
  final now = DateTime.now().toUtc();
  final programme = EpgProgramme.of(
    channelId: 'channel-a',
    start: now.subtract(const Duration(hours: 2)),
    stop: now.subtract(const Duration(hours: 1)),
    title: 'Past programme',
  );

  IptvChannel channel({required String url, String? source}) => IptvChannel.of(
    id: 'channel-a',
    entry: IptvEntry.of(name: 'Channel A', url: url, catchupSource: source, catchupMode: 'default', catchupDays: '1'),
  );

  test('a past programme gets a replay URL only when its template can be built', () {
    final playable = channel(url: 'https://stream.example/live', source: 'https://replay.example/{utc}/{duration}');
    final broken = channel(url: 'https://stream.example/live', source: 'https://replay.example/{unknown}');

    expect(catchupUrlOf(playable, programme), startsWith('https://replay.example/'));
    expect(catchupUrlOf(broken, programme), isNull);
  });

  test('a programme outside the archive window has no replay URL', () {
    final old = EpgProgramme.of(
      channelId: 'channel-a',
      start: now.subtract(const Duration(days: 2)),
      stop: now.subtract(const Duration(days: 2) - const Duration(hours: 1)),
      title: 'Old programme',
    );

    expect(catchupUrlOf(channel(url: 'https://stream.example/live'), old), isNull);
  });

  test('a future programme has no replay URL', () {
    final future = EpgProgramme.of(
      channelId: 'channel-a',
      start: now.add(const Duration(hours: 1)),
      stop: now.add(const Duration(hours: 2)),
      title: 'Future programme',
    );

    expect(catchupUrlOf(channel(url: 'https://stream.example/live'), future), isNull);
  });
}
