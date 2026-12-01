import 'dart:async';

import 'package:live_net/live_net.dart';
import 'package:live_vod/live_vod.dart';
import 'package:test/test.dart';

final class _StoppedTransport extends Object implements LiveHttp {
  final List<LiveRequest> requests = [];

  @override
  Future<LiveResponse> send(LiveRequest request) async {
    requests.add(request);
    if (request.cancelToken.isCancelled) {
      throw CancelledFailure(cause: request.cancelToken.reason);
    }
    throw StateError('the request reached the transport');
  }

  @override
  Future<LiveStreamedResponse> open(LiveRequest request) => throw UnsupportedError('not streamed');

  @override
  void close() {}
}

void main() {
  test('detail, segments and danmaku carry the caller token into the transport', () async {
    for (final name in ['detail', 'segments', 'danmaku']) {
      final http = _StoppedTransport();
      final token = CancelToken()..cancel('left $name');
      final Future<Object?> Function(CancelToken) call = switch (name) {
        'detail' => (cancel) => DouyuVodApi(http).detail('Abcd1234', cancelToken: cancel),
        'segments' => (cancel) => DouyuVodApi(http).replaySegments(
          const DouyuVodVideo(id: 'Abcd1234', title: 'recording', authorId: 'author'),
          cancelToken: cancel,
        ),
        _ => (cancel) => DouyuVodApi(http).danmaku('Abcd1234', const Duration(seconds: 3), cancelToken: cancel),
      };
      await expectLater(call(token), throwsA(isA<CancelledFailure>().having((e) => e.cause, 'cause', 'left $name')));
      expect(http.requests.single.cancelToken, same(token), reason: name);
    }
  });

  test('Huya qualities and SOOP details carry the caller token into the transport', () async {
    for (final name in ['huya', 'soop']) {
      final http = _StoppedTransport();
      final token = CancelToken()..cancel('left $name');
      final Future<Object?> Function(CancelToken) call = switch (name) {
        'huya' => (cancel) => HuyaArchiveApi(http).qualities('123456', cancelToken: cancel),
        _ => (cancel) => SoopArchiveApi(http).detail('123456', cancelToken: cancel),
      };
      await expectLater(call(token), throwsA(isA<CancelledFailure>().having((e) => e.cause, 'cause', 'left $name')));
      expect(http.requests.single.cancelToken, same(token), reason: name);
    }
  });

  test('a timeline seek cancels the page token it hands to its fetcher', () async {
    final tokens = <CancelToken>[];
    final responses = <Completer<DouyuVodDanmakuChunk>>[];
    final emitted = <VodDanmaku>[];
    final timeline = DouyuVodTimeline(
      fetch: (_, token) {
        tokens.add(token);
        final response = Completer<DouyuVodDanmakuChunk>();
        responses.add(response);
        return response.future;
      },
      emit: emitted.add,
      clear: () {},
    )..seek(Duration.zero);
    expect(tokens, hasLength(1));
    timeline.seek(const Duration(seconds: 5));
    expect(tokens.first.isCancelled, isTrue);
    expect(tokens, hasLength(2));

    responses.first.complete(
      const DouyuVodDanmakuChunk(
        messages: [VodDanmaku(progress: Duration(seconds: 1), text: 'old', id: '1', color: 0xffffffff)],
        next: Duration(seconds: 2),
      ),
    );
    responses.last.complete(const DouyuVodDanmakuChunk(messages: [], next: null));
    await Future<void>.delayed(Duration.zero);
    timeline.update(const Duration(seconds: 8), playing: true);
    expect(emitted, isEmpty);
    timeline.dispose();
    expect(tokens.last.isCancelled, isTrue);
  });
}
