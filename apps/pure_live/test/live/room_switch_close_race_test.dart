import 'dart:async' show Completer, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:live_sites/live_sites.dart';
import 'package:live_storage/live_storage.dart';
import 'package:media_core/media_core.dart' show PlayerKernel;
import 'package:pure_live/app/app.dart' show playerKernelProvider, sitesProvider;
import 'package:pure_live/modules/live/room/controller/room_controller.dart' show roomProvider;

final class _FakeRoomAndPlayback implements LiveRoomProvider, LivePlaybackProvider {
  _FakeRoomAndPlayback(this._getRoom);

  final Future<Either<LiveSiteError, LiveRoom>> Function(String roomId) _getRoom;

  @override
  Future<Either<LiveSiteError, LiveRoom>> getRoom(String roomId) => _getRoom(roomId);

  @override
  Future<Either<LiveSiteError, LivePage<LiveRoom>>> getRooms(LivePageRequest request) async =>
      const Left(LiveSiteError.notFound(siteId: 'huya', message: 'unused'));

  @override
  Future<Either<LiveSiteError, List<LivePlayQuality>>> getQualities({required LiveRoom room}) async =>
      const Right(<LivePlayQuality>[]);

  @override
  Future<Either<LiveSiteError, List<LivePlayLine>>> getLines({
    required LiveRoom room,
    LivePlayQuality? quality,
  }) async => const Right(<LivePlayLine>[]);
}

final class _FakeSite implements LiveSite {
  _FakeSite(this.id, this._cap);

  final String id;
  final _FakeRoomAndPlayback _cap;

  @override
  LiveSiteManifest get manifest => LiveSiteManifest(id: id, name: {'en': id}, version: '1', contractVersion: '1');

  @override
  LiveSiteRuntimeInfo get runtimeInfo => const LiveSiteRuntimeInfo(status: LiveSiteStatus.ready);

  @override
  T? capability<T extends LiveSiteCapability>() => _cap is T ? _cap as T : null;

  @override
  Future<void> initialize(LiveSiteContext context) async {}

  @override
  Future<void> dispose() async {}
}

LiveRoom _room(String id, String title) => LiveRoom.normalized(
  platform: 'huya',
  roomId: id,
  content: RoomContent.of(title: title),
).rebuild((b) => b..broadcast.liveStatus = LiveStatus.offline);

void main() {
  setUpAll(() async {
    await StorageStores.openInMemory();
    await StoragePrefs.init();
  });

  test('outgoing RoomPage closeFromPage does not abort or wipe an incoming room during pushReplacement', () async {
    final roomBGate = Completer<Either<LiveSiteError, LiveRoom>>();
    final site = _FakeSite(
      'huya',
      _FakeRoomAndPlayback((roomId) async {
        if (roomId == 'A') return Right(_room('A', 'Room A'));
        return await roomBGate.future;
      }),
    );
    final kernel = PlayerKernel();
    final container = ProviderContainer(
      overrides: [
        playerKernelProvider.overrideWithValue(kernel),
        sitesProvider.overrideWithValue(LiveSiteRegistry([site])),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await kernel.dispose();
    });

    final notifier = container.read(roomProvider.notifier);
    final pageA = Object();
    final pageB = Object();

    // 1. Page A opens room A.
    notifier.claimPage(pageA);
    await notifier.open(platform: 'huya', roomId: 'A', known: _room('A', 'Room A'));
    expect(container.read(roomProvider).room?.ref.roomId, 'A');

    // 2. pushReplacement mounts Page B and starts opening room B (getRoom still in flight).
    notifier.claimPage(pageB);
    final openB = notifier.open(platform: 'huya', roomId: 'B', known: _room('B', 'Seed B'));
    await Future<void>.microtask(() {});

    // 3. Outgoing Page A disposes while room B's getRoom is still pending.
    unawaited(notifier.closeFromPage(expectedKey: 'huya:A', pageToken: pageA));
    await Future<void>.delayed(Duration.zero);

    // 4. Room B's getRoom resolves — must NOT have been cancelled or wiped to null.
    roomBGate.complete(Right(_room('B', 'Loaded Room B')));
    await openB;
    await Future<void>.delayed(Duration.zero);

    final finalState = container.read(roomProvider);
    expect(finalState.room?.ref.roomId, 'B');
    expect(finalState.room?.content.title, 'Loaded Room B');
  });

  test('leaving RoomPage normally still tears down and resets roomProvider state', () async {
    final site = _FakeSite('huya', _FakeRoomAndPlayback((roomId) async => Right(_room(roomId, 'Room $roomId'))));
    final kernel = PlayerKernel();
    final container = ProviderContainer(
      overrides: [
        playerKernelProvider.overrideWithValue(kernel),
        sitesProvider.overrideWithValue(LiveSiteRegistry([site])),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await kernel.dispose();
    });

    final notifier = container.read(roomProvider.notifier);
    final pageA = Object();
    notifier.claimPage(pageA);
    await notifier.open(platform: 'huya', roomId: 'A', known: _room('A', 'Room A'));
    expect(container.read(roomProvider).room?.ref.roomId, 'A');

    await notifier.closeFromPage(expectedKey: 'huya:A', pageToken: pageA);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(roomProvider).room, isNull);
  });
}
