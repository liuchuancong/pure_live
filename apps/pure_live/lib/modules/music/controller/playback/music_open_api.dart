import 'dart:async' show Timer, unawaited;
import 'dart:convert' show jsonEncode;
import 'dart:io'
    show ContentType, HttpRequest, HttpResponse, HttpServer, InternetAddress, InternetAddressType, NetworkInterface;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;

import 'package:pure_live/app/logging/app_log.dart';
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show MusicFavouritesController, musicFavouritesProvider, musicTrackKey;
import 'package:pure_live/modules/music/controller/playback/music_playback.dart';
import 'package:pure_live/modules/music/controller/settings/music_settings_store.dart'
    show readMusicPrefBool, readMusicPrefInt, writeMusicPrefBool, writeMusicPrefInt;

/// The preference the open-API switch is kept under.
const String kMusicOpenApiEnabledKey = 'music.openapi.enabled';

/// The preference the open-API port is kept under.
const String kMusicOpenApiPortKey = 'music.openapi.port';

/// The preference the LAN switch is kept under, the reference's
/// `openAPI.bindLan`.
const String kMusicOpenApiLanKey = 'music.openapi.lan';

/// The port lx-music's open API answers on by default.
const int kMusicOpenApiDefaultPort = 23331;

/// The status keys the flat answers speak, the reference's
/// LX.Player.Status in its own order.
const List<String> kMusicOpenApiStatusKeys = [
  'status',
  'name',
  'singer',
  'albumName',
  'picUrl',
  'progress',
  'duration',
  'playbackRate',
  'lyricLineText',
  'lyricLineAllText',
  'lyric',
  'tlyric',
  'rlyric',
  'lxlyric',
  'collect',
  'volume',
  'mute',
];

/// The keys a subscription without `?filter=` follows, the reference's
/// defaultFilter.
const List<String> kMusicOpenApiDefaultFilter = [
  'status',
  'name',
  'singer',
  'albumName',
  'lyricLineText',
  'duration',
  'progress',
  'playbackRate',
];

/// Reads a subscription's `?filter=`: a comma list kept in status-key order,
/// falling back to the default when it names nothing known — the reference's
/// parseFilter.
List<String> musicOpenApiParseFilter(String? raw) {
  if (raw == null || raw.isEmpty) return kMusicOpenApiDefaultFilter;
  final requested = raw.split(',');
  final keys = [
    for (final key in kMusicOpenApiStatusKeys)
      if (requested.contains(key)) key,
  ];
  return keys.isEmpty ? kMusicOpenApiDefaultFilter : keys;
}

/// The reference's status verb for a playback state: an error wins, then
/// playing, then a loaded track sits paused, and with nothing loaded the
/// player is `stoped` (the reference's spelling).
String musicOpenApiStatusName(audio.AudioPlaybackState state) {
  if (state.error != null) return 'error';
  if (state.playing) return 'playing';
  return state.hasTrack ? 'paused' : 'stoped';
}

/// The reference's lxlyric track. v2 keeps word timing inside the parsed
/// lines, so the enhanced-LRC rendering stands in: each line with word tags
/// reads `[mm:ss.xx]<mm:ss.xx>word…`, a lyric with none contributes ''.
String musicOpenApiLxLyricOf(audio.LyricDocument? document) {
  if (document == null) return '';
  final buffer = StringBuffer();
  for (final line in document.lines) {
    if (line.words.isEmpty) continue;
    buffer
      ..write('[')
      ..write(_lrcTimestamp(line.start))
      ..write(']');
    for (final word in line.words) {
      buffer
        ..write('<')
        ..write(_lrcTimestamp(word.start))
        ..write('>')
        ..write(word.text);
    }
    buffer.write('\n');
  }
  return buffer.toString().trimRight();
}

String _lrcTimestamp(Duration time) {
  final minutes = time.inMinutes.toString().padLeft(2, '0');
  final seconds = (time.inSeconds % 60).toString().padLeft(2, '0');
  final centis = ((time.inMilliseconds % 1000) ~/ 10).toString().padLeft(2, '0');
  return '$minutes:$seconds.$centis';
}

/// What a route answers with: a JSON body by default, or a plain string for
/// the routes that speak text and the failures.
final class _ApiAnswer {
  const _ApiAnswer(this.status, this.body);

  final int status;
  final Object? body;
}

final class _ApiSubscription {
  _ApiSubscription(this.keys, this.status);

  final List<String> keys;
  Map<String, Object?> status;
}

/// lx-music's local open API: an HTTP endpoint other devices and scripts use
/// to drive and read the player. The routes are the reference's (`/status`,
/// `/lyric`, `/lyric-all`, `/toggle`, `/play`, `/pause`, `/skip`, `/back`,
/// `/seek`, `/volume`, `/mute`, `/collect`, `/uncollect` and the
/// `/subscribe-player-status` stream), with `/subscribe-player-status`
/// pushing one `event:` per changed status key.
final class MusicOpenApi {
  /// An open API over the player controller, its current state, the lyric
  /// loader and the favourites. The controller is read per route through
  /// [_playerOf]: the module guard rebuilds the player on every module
  /// switch, and a controller held from the last session would answer
  /// every command from a disposed engine.
  MusicOpenApi(
    this._playerOf,
    this._readState, {
    required this._loadLyric,
    required this._favourites,
    required this._isFavourite,
  });

  final MusicOpenApiPlayer Function() _playerOf;
  final audio.AudioPlaybackState Function() _readState;
  final Future<audio.LyricDocument> Function({bool force}) _loadLyric;
  final MusicFavouritesController _favourites;
  final bool Function(audio.MusicTrack track) _isFavourite;
  HttpServer? _server;
  final Map<HttpResponse, _ApiSubscription> _subscribers = {};
  audio.LyricDocument? _lyric;
  String? _lyricKey;
  bool _pushing = false;
  bool _pushPending = false;

  /// Whether the endpoint is answering.
  bool get running => _server != null;

  /// Re-arms the endpoint without touching the persisted switches — the
  /// settings page's retry for a start that could not bind. The provider
  /// hands its own resync over; null until that lands.
  void Function()? resync;

  /// The address the endpoint answers on, the reference's status line. A LAN
  /// bind sits on `0.0.0.0`, which no other device can dial — the status line
  /// and its copy button name the machine's LAN address instead (resolved at
  /// bind time, the one async moment this sync status line has).
  String address(int port) {
    if (!running) return '';
    final bound = _server?.address;
    final host = switch (bound) {
      null => '127.0.0.1',
      _ when bound == InternetAddress.anyIPv4 => _lanHost ?? bound.address,
      _ => bound.address,
    };
    return 'http://$host:$port';
  }

  /// The machine's LAN address at bind time, or null when the loopback is
  /// the only road or the platform keeps its interfaces to itself.
  String? _lanHost;

  /// The machine's first site-local IPv4 address, or null.
  Future<String?> _resolveLanHost() async {
    try {
      for (final interface in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
        for (final address in interface.addresses) {
          if (!address.isLoopback) return address.address;
        }
      }
    } on Object {
      // No interface walk — the bind's own name is the honest fallback.
    }
    return null;
  }

  /// Binds the endpoint on [port] — the loopback alone, or every interface
  /// when [lan] is on, the reference's bindLan — replacing any running one.
  Future<void> start(int port, {required bool lan}) async {
    await stop();
    _server = await HttpServer.bind(lan ? InternetAddress.anyIPv4 : InternetAddress.loopbackIPv4, port);
    _lanHost = lan ? await _resolveLanHost() : null;
    _server!.listen(
      (request) async {
        try {
          await _serve(request);
        } on Object {
          // A bad request still gets an answer below.
        }
      },
      onError: (Object error) {
        // An accept-level failure cancels the listener out from under
        // `running`; the dead socket is torn down so the gate's status follows
        // it instead of reporting an endpoint nothing answers.
        appLog.forCategory('music.open_api').warning('the endpoint listener failed', fields: {'error': '$error'});
        final server = _server;
        _server = null;
        unawaited(server?.close(force: true));
      },
    );
  }

  /// Stops answering and drops every subscription.
  Future<void> stop() async {
    final server = _server;
    _server = null;
    _lanHost = null;
    _subscribers.clear();
    await server?.close(force: true);
  }

  Future<void> _serve(HttpRequest request) async {
    if (request.uri.path == '/subscribe-player-status') {
      try {
        await _serveSubscription(request);
      } on Object {
        // A status read that fails must not leave the SSE response hanging
        // forever; the client sees the connection drop and reconnects.
        unawaited(request.response.close());
      }
      return;
    }
    _ApiAnswer answer;
    try {
      answer = await _route(request);
    } on Object {
      answer = const _ApiAnswer(500, 'Error');
    }
    final response = request.response;
    final body = answer.body is String ? answer.body! as String : jsonEncode(answer.body);
    response
      ..statusCode = answer.status
      ..headers.add('Access-Control-Allow-Origin', '*')
      ..headers.contentType = answer.body is String ? ContentType('text', 'plain', charset: 'utf-8') : _jsonType
      ..write(body);
    await response.close();
  }

  static final ContentType _jsonType = ContentType('application', 'json', charset: 'utf-8');

  Future<_ApiAnswer> _route(HttpRequest request) async {
    final path = request.uri.path;
    final query = request.uri.queryParameters;
    switch (path) {
      case '/status':
        final status = await _playerStatus();
        return _ApiAnswer(200, {for (final key in musicOpenApiParseFilter(query['filter'])) key: status[key]});
      case '/lyric':
        final status = await _playerStatus();
        return _ApiAnswer(200, status['lyric']! as String);
      case '/lyric-all':
        final status = await _playerStatus();
        return _ApiAnswer(200, {
          'lyric': status['lyric'],
          'tlyric': status['tlyric'],
          'rlyric': status['rlyric'],
          'lxlyric': status['lxlyric'],
        });
      case '/toggle':
        await _playerOf().toggle();
      case '/play':
        await _playerOf().playCurrent();
      case '/pause':
        await _playerOf().pause();
      case '/skip':
        await _playerOf().next();
      case '/back':
        await _playerOf().previous();
      case '/seek':
        final seconds = double.tryParse(query['offset'] ?? query['t'] ?? query['time'] ?? '');
        // A track still probing answers no duration; the upper bound stands
        // down for it and the player's own clamp takes the offset — the
        // reference's seek verb accepts and clamps.
        final known = state.duration > Duration.zero;
        if (seconds == null || seconds < 0 || (known && seconds > state.duration.inMilliseconds / 1000)) {
          return const _ApiAnswer(400, 'Invalid offset');
        }
        await _playerOf().seek(Duration(milliseconds: (seconds * 1000).round()));
      case '/volume':
        return await _setVolume(query);
      case '/mute':
        return await _setMute(query);
      case '/collect':
        await _setCollected(true);
      case '/uncollect':
        await _setCollected(false);
      default:
        return const _ApiAnswer(401, 'Forbidden');
    }
    return const _ApiAnswer(200, {'code': 0});
  }

  /// The reference takes `?volume=` as 0–100; the module's earlier
  /// `?v=`/`?value=` spelling read a 0–1 fraction and still does.
  Future<_ApiAnswer> _setVolume(Map<String, String> query) async {
    final reference = query['volume'];
    if (reference != null) {
      final value = int.tryParse(reference);
      if (value == null || value < 0 || value > 100) return const _ApiAnswer(400, 'Invalid volume');
      await _playerOf().setVolume(value / 100);
    } else {
      final legacy = query['v'] ?? query['value'];
      final value = legacy == null ? null : double.tryParse(legacy);
      if (value != null) await _playerOf().setVolume(value.clamp(0, 1).toDouble());
    }
    return _ApiAnswer(200, {'code': 0, 'volume': (state.volume.clamp(0, 1) * 100).round()});
  }

  /// The reference takes `?mute=true|false` strictly; the module's earlier
  /// `?v=`/`?value=` spelling still answers `1`/`true`.
  Future<_ApiAnswer> _setMute(Map<String, String> query) async {
    final reference = query['mute'];
    if (reference != null) {
      if (reference != 'true' && reference != 'false') return const _ApiAnswer(400, 'Invalid mute value');
      await _playerOf().setMuted(muted: reference == 'true');
    } else {
      final legacy = query['v'] ?? query['value'];
      if (legacy != null) await _playerOf().setMuted(muted: legacy == '1' || legacy == 'true');
    }
    return _ApiAnswer(200, {'code': 0, 'mute': state.muted});
  }

  /// Collect is the reference's love: only added when absent, uncollect
  /// only removed when present.
  Future<void> _setCollected(bool love) async {
    final track = state.track;
    if (track == null || _isFavourite(track) == love) return;
    await _favourites.toggle(track);
  }

  /// Answers a subscription: the event-stream headers, an initial event per
  /// filtered key, and the socket joins the push set until it hangs up.
  Future<void> _serveSubscription(HttpRequest request) async {
    final response = request.response;
    final keys = musicOpenApiParseFilter(request.uri.queryParameters['filter']);
    response
      ..statusCode = 200
      ..bufferOutput = false
      ..headers.chunkedTransferEncoding = true
      ..headers.contentType = ContentType('text', 'event-stream')
      ..headers.add('Connection', 'keep-alive')
      ..headers.add('Cache-Control', 'no-cache')
      ..headers.add('Access-Control-Allow-Origin', '*');
    final status = await _playerStatus();
    _subscribers[response] = _ApiSubscription(keys, status);
    unawaited(response.done.then((_) => _subscribers.remove(response)));
    response.write(_eventsText(keys, status));
    await response.flush();
  }

  /// Pushes what changed since each subscriber's own last snapshot; the
  /// player and the favourites both call in. Coalesces a change arriving
  /// while a push is still writing — position ticks outpace the lyric read.
  void pushPlayerStatus() {
    if (_subscribers.isEmpty) return;
    unawaited(_pushStatus());
  }

  Future<void> _pushStatus() async {
    if (_pushing) {
      _pushPending = true;
      return;
    }
    _pushing = true;
    try {
      while (true) {
        _pushPending = false;
        final status = await _playerStatus();
        if (_subscribers.isNotEmpty) {
          for (final subscriber in _subscribers.keys.toList(growable: false)) {
            final subscription = _subscribers[subscriber];
            if (subscription == null) continue;
            final changed = <String, Object?>{
              for (final entry in status.entries)
                if (subscription.status[entry.key] != entry.value) entry.key: entry.value,
            };
            subscription.status = status;
            final text = _eventsText(subscription.keys, changed);
            if (text.isEmpty) continue;
            try {
              subscriber.write(text);
              unawaited(subscriber.flush().then((_) {}, onError: (_) => _subscribers.remove(subscriber)));
            } on Object {
              _subscribers.remove(subscriber);
            }
          }
        }
        if (!_pushPending) return;
      }
    } finally {
      _pushing = false;
    }
  }

  /// The events for [values] — the full status for a snapshot, the changed
  /// keys for a push (an absent key writes nothing).
  String _eventsText(List<String> keys, Map<String, Object?> values) {
    final buffer = StringBuffer();
    for (final key in keys) {
      final value = values[key];
      if (value == null) continue;
      buffer
        ..write('event: $key\n')
        ..write('data: ${jsonEncode(value)}\n\n');
    }
    return buffer.toString();
  }

  audio.AudioPlaybackState get state => _readState();

  /// The player in the reference's status shape: the track's names, the
  /// clock and the rate, the lyric document's four tracks and the current
  /// line, the collect flag, the volume in the reference's 0–100.
  Future<Map<String, Object?>> _playerStatus() async {
    final state = this.state;
    final track = state.track;
    final document = await _lyricFor(state);
    final line = document != null && document.isSynchronized ? document.lineAt(state.position) : null;
    final lineText = line?.text ?? '';
    final extended = line?.secondaryTexts().join('\n') ?? '';
    return {
      'status': musicOpenApiStatusName(state),
      'name': track?.title ?? '',
      'singer': track?.artist ?? '',
      'albumName': track?.album ?? '',
      'picUrl': track?.coverUri?.toString() ?? '',
      'progress': state.position.inMilliseconds / 1000,
      'duration': state.duration.inMilliseconds / 1000,
      'playbackRate': state.rate,
      'lyricLineText': lineText,
      'lyricLineAllText': extended.isEmpty ? lineText : '$lineText\n$extended',
      'lyric': document?.raw ?? '',
      'tlyric': document?.rawTranslation ?? '',
      'rlyric': document?.rawRomanization ?? '',
      'lxlyric': musicOpenApiLxLyricOf(document),
      'collect': track != null && _isFavourite(track),
      'volume': (state.volume.clamp(0, 1) * 100).round(),
      'mute': state.muted,
    };
  }

  /// The current track's lyric, reloaded when the track, the viewer offset
  /// or the revision changes — the player page's own reload condition. The
  /// loader caches per track, so concurrent reads share one fetch.
  Future<audio.LyricDocument?> _lyricFor(audio.AudioPlaybackState state) async {
    final track = state.track;
    if (track == null) {
      _lyricKey = null;
      _lyric = null;
      return null;
    }
    final key = '${musicTrackKey(track)}|${state.lyricOffset.inMilliseconds}|${state.lyricRevision}';
    if (key == _lyricKey) return _lyric;
    _lyricKey = key;
    _lyric = null;
    audio.LyricDocument document;
    try {
      document = await _loadLyric();
    } on Object {
      // The latched key would otherwise answer every later push for this
      // song without retrying: the player page's loader has a force path,
      // this read does not, so a single failed fetch must not become “this
      // song has no lyric” for the whole track.
      if (key == _lyricKey) _lyricKey = null;
      return null;
    }
    if (key != _lyricKey) return null;
    // The loader reads the engine's *current* track; if the engine moved on
    // while this fetch was in flight, the answer belongs to the new song and
    // must not be cached under the old one.
    final current = _readState().track;
    if (current == null || musicTrackKey(current) != musicTrackKey(track)) return null;
    _lyric = document;
    return document;
  }
}

/// The open API's on/off switch, persisted like the rest of the module's
/// settings. Changing it restarts the endpoint.
final class MusicOpenApiGate extends Notifier<bool> {
  @override
  bool build() => readMusicPrefBool(kMusicOpenApiEnabledKey) ?? false;

  /// Turns the endpoint on or off.
  Future<void> set({required bool enabled}) async {
    state = enabled;
    await writeMusicPrefBool(kMusicOpenApiEnabledKey, value: enabled);
  }
}

/// The open API's port, persisted; a change restarts the endpoint.
final class MusicOpenApiPort extends Notifier<int> {
  @override
  int build() => readMusicPrefInt(kMusicOpenApiPortKey) ?? kMusicOpenApiDefaultPort;

  /// Sets the listening port; a value outside 1–65535 keeps the previous
  /// one (privileged ports under 1024 pass through here and surface as a
  /// bind failure with its retry row, not as a rejected write).
  Future<void> set(int port) async {
    if (port < 1 || port > 65535) return;
    state = port;
    await writeMusicPrefInt(kMusicOpenApiPortKey, port);
  }
}

/// The open API's LAN switch, the reference's `openAPI.bindLan`; a change
/// rebinds the endpoint through the running gate.
final class MusicOpenApiLan extends Notifier<bool> {
  @override
  bool build() => readMusicPrefBool(kMusicOpenApiLanKey) ?? false;

  /// Turns LAN access on or off.
  Future<void> set({required bool lan}) async {
    state = lan;
    await writeMusicPrefBool(kMusicOpenApiLanKey, value: lan);
  }
}

/// The module's open API, started and stopped by the gate, port and LAN
/// switch; the player and favourites feed the status stream.
final musicOpenApiProvider = Provider<MusicOpenApi>((ref) {
  final api = MusicOpenApi(
    () => ref.read(musicPlayerProvider.notifier),
    () => ref.read(musicPlayerProvider),
    loadLyric: ({force = false}) => ref.read(musicPlayerProvider.notifier).loadLyric(force: force),
    favourites: ref.read(musicFavouritesProvider.notifier),
    isFavourite: (track) => ref.read(musicFavouritesProvider).contains(track),
  );
  var syncing = Future<void>.value();
  // The deferred retry after a failed bind, cancelled on rebuild so a
  // disposed ref never runs it. It is armed only by the failure path: a
  // healthy endpoint must not be stopped and rebound — that would drop
  // every subscriber that connected in the meantime for nothing.
  Timer? retry;
  Future<void> sync() async {
    if (!ref.mounted) return;
    final latch = ref.read(musicOpenApiStartFailedProvider.notifier);
    try {
      if (ref.read(musicOpenApiGateProvider)) {
        await api.start(ref.read(musicOpenApiPortProvider), lan: ref.read(musicOpenApiLanProvider));
        latch.failed = false;
      } else {
        await api.stop();
        latch.failed = false;
      }
    } on Object catch (error) {
      // A port can be occupied temporarily; the deferred retry gets another
      // attempt without taking the player down with the endpoint. The
      // failure is not silent, though: the gate stays on while nothing
      // answers, so the settings page is told and the log keeps the reason.
      latch.failed = true;
      appLog
          .forCategory('music.open_api')
          .warning(
            'the endpoint could not bind',
            fields: {'port': ref.read(musicOpenApiPortProvider), 'error': '$error'},
          );
      retry?.cancel();
      // The same serialized lane a scheduleSync walks — never a parallel
      // bind racing the config-change path.
      retry = Timer(const Duration(seconds: 2), () {
        syncing = syncing.then((_) => sync());
      });
    }
  }

  void scheduleSync() {
    syncing = syncing.then((_) => sync());
  }

  scheduleSync();
  api.resync = scheduleSync;
  ref
    ..listen(musicOpenApiGateProvider, (_, _) => scheduleSync())
    ..listen(musicOpenApiPortProvider, (_, _) => scheduleSync())
    ..listen(musicOpenApiLanProvider, (_, _) => scheduleSync())
    ..listen(musicPlayerProvider, (_, _) => api.pushPlayerStatus())
    ..listen(musicFavouritesProvider, (_, _) => api.pushPlayerStatus())
    ..onDispose(() {
      retry?.cancel();
      api.resync = null;
      unawaited(api.stop());
    });
  return api;
}, dependencies: [musicPlayerProvider]);

final musicOpenApiGateProvider = NotifierProvider<MusicOpenApiGate, bool>(MusicOpenApiGate.new);
final musicOpenApiPortProvider = NotifierProvider<MusicOpenApiPort, int>(MusicOpenApiPort.new);
final musicOpenApiLanProvider = NotifierProvider<MusicOpenApiLan, bool>(MusicOpenApiLan.new);

/// Whether the last gate-asked start could not bind. The settings page reads
/// it so a dead endpoint stops pretending to be on; every later sync — a
/// gate, port or LAN change — rewrites it.
final musicOpenApiStartFailedProvider = NotifierProvider<_MusicOpenApiStartFailed, bool>(_MusicOpenApiStartFailed.new);

final class _MusicOpenApiStartFailed extends Notifier<bool> {
  @override
  bool build() => false;

  /// True after a bind that refused; false once the endpoint answers again.
  // ignore: avoid_setters_without_getters
  set failed(bool value) => state = value;
}
