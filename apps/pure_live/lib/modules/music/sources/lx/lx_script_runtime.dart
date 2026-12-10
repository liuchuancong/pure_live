import 'dart:async' show Completer, Future, TimeoutException, unawaited;
import 'dart:convert' show jsonEncode;

import 'package:fjs/fjs.dart';
import 'package:live_net/live_net.dart';
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/network/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/modules/music/sources/custom/music_sources.dart' show MusicCustomSource, musicSourcesProvider;
import 'package:pure_live/modules/music/sources/lx/lx_script_prelude.dart' show lxScriptPrelude;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lx_script_runtime.g.dart';

/// A source a script declared in its `inited` event.
final class LxScriptSource {
  /// Creates a source capability.
  const LxScriptSource({required this.id, required this.actions, required this.qualitys});

  /// The platform key (`kw`, `kg`, `tx`, `wy`, `mg`, `local`).
  final String id;

  /// Actions the script handles; only `musicUrl` is used here.
  final List<String> actions;

  /// Quality names the script advertises.
  final List<String> qualitys;

  /// Whether this source can resolve a playable URL.
  bool get canResolve => actions.contains('musicUrl');
}

/// The actions the lx-music protocol routes for each source. The desktop host
/// keeps `musicUrl` for the online platforms and adds `lyric`/`pic` for the
/// local one; a script advertising anything else is filtered at init, never
/// asked (`userApi/renderer/preload.js:37`).
const Map<String, List<String>> _lxProtocolActions = {
  'kw': ['musicUrl'],
  'kg': ['musicUrl'],
  'tx': ['musicUrl'],
  'wy': ['musicUrl'],
  'mg': ['musicUrl'],
  'local': ['musicUrl', 'lyric', 'pic'],
};

/// The tiers the protocol names, the same list that host filters against; the
/// local source plays files and so has none.
const List<String> _lxProtocolQualitys = ['128k', '320k', 'flac', 'flac24bit'];

/// What a script may actually be asked for under its own hand: the declared
/// actions and tiers kept down to the protocol's, or nothing at all when the
/// script names a source the protocol does not route.
///
/// Advertising is not ability — a script that claims a fifth tier, or a
/// source of its own invention, would otherwise be trusted with a request no
/// platform behind it can answer.
LxScriptSource? lxScriptSourceCaps(String id, List<String> actions, List<String> qualitys) {
  final allowed = _lxProtocolActions[id];
  if (allowed == null) return null;
  final tiers = id == 'local' ? const <String>[] : _lxProtocolQualitys;
  return LxScriptSource(
    id: id,
    actions: [
      for (final action in actions)
        if (allowed.contains(action)) action,
    ],
    qualitys: [
      for (final quality in qualitys)
        if (tiers.contains(quality)) quality,
    ],
  );
}

/// One loaded lx-music script and its declared sources.
final class LxScriptInstance {
  LxScriptInstance({required this.source, required this.engine});

  /// The imported script.
  final MusicCustomSource source;

  /// Its engine; one engine per script, so a broken script cannot take the
  /// others down with it.
  final JsEngine engine;

  /// The sources declared by `lx.send('inited', …)`.
  Map<String, LxScriptSource> sources = const {};

  /// Why the script failed, when it did.
  String? error;

  /// Whether the script finished its handshake.
  bool inited = false;

  final Completer<void> ready = Completer<void>();

  /// Whether [id] is declared and can resolve URLs.
  bool supports(String id) => sources[id]?.canResolve ?? false;

  /// The tiers the script advertises for [id].
  List<String> qualitysFor(String id) => sources[id]?.qualitys ?? const [];

  /// Releases the engine.
  Future<void> dispose() async {
    try {
      await engine.close();
    } on Object {
      // A closed engine is already gone.
    }
  }
}

/// Runs imported lx-music scripts in fjs (QuickJS).
///
/// The desktop and mobile clients expose exactly this contract to a source
/// script: `lx.on('request', handler)`, `lx.send('inited', …)`,
/// `lx.request(url, options, callback)` and `lx.utils`. The bridge below
/// implements that contract on the app side — HTTP across the bridge and the
/// buffer/crypto/zlib helpers in the prelude — and calls the script's
/// `request` handler for a song URL.
final class LxScriptRuntime {
  LxScriptRuntime({required LiveHttp transport}) : _http = transport;

  final LiveHttp _http;
  final Set<String> _cancelled = <String>{};
  List<LxScriptInstance> _instances = const [];
  List<MusicCustomSource> _sources = const [];
  List<String> _errors = const [];
  Future<void>? _loading;
  int _generation = 0;
  bool _loaded = false;

  /// Problems the last load reported, one per script that failed.
  List<String> get errors => _errors;

  /// Loaded scripts, in import order.
  List<LxScriptInstance> get instances => _instances;

  /// Whether at least one script can resolve a URL for [sourceId].
  bool supports(String sourceId) => _instances.any((instance) => instance.supports(sourceId));

  /// The tiers declared for [sourceId], in the order the scripts declared.
  List<String> qualitysFor(String sourceId) {
    final seen = <String>{};
    return [
      for (final instance in _instances)
        for (final quality in instance.qualitysFor(sourceId))
          if (seen.add(quality)) quality,
    ];
  }

  /// Loads [sources], replacing every engine from the previous run.
  Future<void> load(List<MusicCustomSource> sources) {
    _sources = List<MusicCustomSource>.unmodifiable(sources);
    final generation = ++_generation;
    final future = _load(sources, generation);
    _loading = future;
    return future;
  }

  /// Makes sure the current imported scripts are loaded.
  Future<void> ensureLoaded() async {
    final pending = _loading;
    if (pending != null) await pending;
    if (!_loaded) await load(_sources);
  }

  /// Asks the newest script that supports [track]'s platform for a URL.
  ///
  /// Returns null when no script answers; the source then uses its own
  /// fallback URL. A script that throws is skipped so one broken source does
  /// not lose the song.
  Future<String?> resolveMusicUrl(audio.MusicTrack track, String quality) async {
    await ensureLoaded();
    for (final instance in _instances.reversed) {
      if (!instance.supports(track.sourceId)) continue;
      try {
        final payload = jsonEncode({
          'source': track.sourceId,
          'action': 'musicUrl',
          'info': {'type': quality, 'musicInfo': lxMusicInfo(track, qualitys: instance.qualitysFor(track.sourceId))},
        });
        // A community script is untrusted code: a handler that never
        // settles (a promise nobody resolves, an infinite loop) would hang
        // this eval — and past it the whole play chain, since a hang raises
        // nothing for the ladder's catches to see. The bound rides the
        // bridge's own worst case: one request's timeout clamps at 60s
        // (`_onHttp`), so 65s never cuts a script that answers; a hung one
        // times out into the catch and the next script gets its turn (the
        // init handshake's 8s bound, scaled to the request budget).
        final result = await instance.engine
            .eval(source: JsCode.code('await globalThis.__lxInvoke($payload)'), options: JsEvalOptions.withPromise())
            .timeout(const Duration(seconds: 65));
        final value = result.value;
        if (value is String && _isUrl(value)) return value;
      } on Object {
        // Try the next script — a timeout lands here too.
      }
    }
    return null;
  }

  Future<void> _load(List<MusicCustomSource> sources, int generation) async {
    final active = [
      for (final source in sources)
        if (source.enabled) source,
    ];
    if (active.isEmpty) {
      final old = _instances;
      _instances = const [];
      for (final instance in old) {
        unawaited(instance.dispose());
      }
      if (generation == _generation) {
        _errors = const [];
        _loaded = true;
      }
      return;
    }
    try {
      await _ensureLib();
    } on Object catch (failure) {
      appLog.forCategory('music.script').warning('script runtime step failed', fields: {'error': '$failure'});
      _errors = ['fjs: $failure'];
      _loaded = true;
      return;
    }
    final old = _instances;
    _instances = const [];
    for (final instance in old) {
      unawaited(instance.dispose());
    }
    final loaded = <LxScriptInstance>[];
    final errors = <String>[];
    for (final source in active) {
      if (generation != _generation) {
        for (final instance in loaded) {
          unawaited(instance.dispose());
        }
        return;
      }
      try {
        final instance = await _create(source);
        loaded.add(instance);
        if (instance.error != null) errors.add('${source.name}: ${instance.error}');
      } on Object catch (failure) {
        appLog.forCategory('music.script').warning('script runtime step failed', fields: {'error': '$failure'});
        errors.add('${source.name}: $failure');
      }
    }
    if (generation != _generation) {
      for (final instance in loaded) {
        unawaited(instance.dispose());
      }
      return;
    }
    _instances = loaded;
    _errors = errors;
    _loaded = true;
  }

  static Future<void>? _lib;
  static Future<void> _ensureLib() {
    final attempt = _lib ??= LibFjs.init();
    // A failed boot must not pin the runtime dead for the session: the
    // in-flight dedup only covers the attempt running now, and a failed one
    // hands its slot back so the next load asks again.
    unawaited(
      attempt.catchError((Object _) {
        if (identical(_lib, attempt)) _lib = null;
      }),
    );
    return attempt;
  }

  Future<LxScriptInstance> _create(MusicCustomSource source) async {
    final engine = await JsEngine.create(
      builtins: const JsBuiltinOptions(
        console: true,
        timers: true,
        buffer: true,
        crypto: true,
        zlib: true,
        url: true,
        exceptions: true,
      ),
    );
    final instance = LxScriptInstance(source: source, engine: engine);
    try {
      await engine.init(bridge: (value) => _bridge(value, instance));
      await engine.eval(
        source: const JsCode.code(lxScriptPrelude),
        options: JsEvalOptions(global: true, strict: false),
      );
      await engine.eval(
        source: JsCode.code(
          'globalThis.lx.currentScriptInfo = ${jsonEncode({'name': source.name, 'description': source.description, 'version': source.version, 'author': source.author, 'homepage': source.homepage, 'rawScript': source.script})};',
        ),
        options: JsEvalOptions(global: true, strict: false),
      );
      await engine.eval(source: JsCode.code(source.script), options: JsEvalOptions(global: true, strict: false));
      try {
        await instance.ready.future.timeout(const Duration(seconds: 8));
      } on TimeoutException {
        instance.error ??= 'inited event was not sent';
        if (!instance.ready.isCompleted) instance.ready.complete();
      }
    } on Object catch (failure) {
      appLog.forCategory('music.script').warning('script runtime step failed', fields: {'error': '$failure'});
      instance.error ??= '$failure';
      if (!instance.ready.isCompleted) instance.ready.complete();
    }
    return instance;
  }

  Future<JsResult> _bridge(JsValue value, LxScriptInstance instance) async {
    final raw = value.value;
    if (raw is! Map) return const JsResult.ok(JsValue.none());
    final payload = <String, Object?>{};
    for (final entry in raw.entries) {
      payload['${entry.key}'] = entry.value;
    }
    switch (payload['kind']) {
      case 'send':
        _onSend(payload, instance);
        return const JsResult.ok(JsValue.none());
      case 'http':
        final id = payload['id'] as String? ?? '';
        try {
          final result = await _request(id, payload);
          return JsResult.ok(JsValue.from(result));
        } on Object catch (failure) {
          return JsResult.ok(JsValue.from({'error': '$failure'}));
        } finally {
          _cancelled.remove(id);
        }
      case 'cancel':
        final id = payload['id'] as String?;
        if (id != null) _cancelled.add(id);
        return const JsResult.ok(JsValue.none());
      default:
        return const JsResult.ok(JsValue.none());
    }
  }

  void _onSend(Map<String, Object?> payload, LxScriptInstance instance) {
    if (payload['event'] != 'inited') return;
    final data = payload['data'];
    // Since lx-music 2.5 `inited` no longer carries `status`; a script that
    // fails initialization throws before sending it instead.
    if (data is Map && data['status'] != false && data['sources'] is Map) {
      final sources = data['sources'] as Map;
      final declared = <String, LxScriptSource>{};
      for (final entry in sources.entries) {
        final id = '${entry.key}';
        final info = entry.value;
        if (info is! Map) continue;
        final caps = lxScriptSourceCaps(
          id,
          [for (final action in _list(info['actions'])) '$action'],
          [for (final quality in _list(info['qualitys'])) '$quality'],
        );
        if (caps != null) declared[id] = caps;
      }
      instance
        ..sources = declared
        ..inited = true
        ..error = null;
    } else {
      final message = data is Map ? data['message'] : null;
      instance.error = message is String && message.isNotEmpty
          ? message
          : data is Map
          ? 'inited event has no sources'
          : 'inited event has no payload';
    }
    if (!instance.ready.isCompleted) instance.ready.complete();
  }

  Future<Map<String, Object?>> _request(String id, Map<String, Object?> payload) async {
    if (_cancelled.remove(id)) return const {'cancelled': true};
    final url = payload['url'];
    final options = payload['options'];
    if (url is! String) return const {'error': 'missing url'};
    final settings = options is Map ? options.cast<String, Object?>() : const <String, Object?>{};
    final method = '${settings['method'] ?? 'get'}'.toUpperCase();
    final headers = <String, String>{};
    final rawHeaders = settings['headers'];
    if (rawHeaders is Map) {
      for (final entry in rawHeaders.entries) {
        headers['${entry.key}'] = '${entry.value}';
      }
    }
    final form = settings['form'];
    final formData = settings['formData'];
    final body = settings['body'];
    String? encoded;
    String? contentType;
    if (form is Map || formData is Map) {
      final fields = (form ?? formData)! as Map;
      encoded = [
        for (final MapEntry<dynamic, dynamic> entry in fields.entries)
          '${Uri.encodeQueryComponent('${entry.key}')}=${Uri.encodeQueryComponent('${entry.value}')}',
      ].join('&');
      contentType = 'application/x-www-form-urlencoded';
    } else if (body is Map || body is List) {
      encoded = jsonEncode(body);
      contentType = 'application/json';
    } else if (body is String) {
      encoded = body;
    }
    final requested = (settings['timeout'] as num?)?.toInt();
    final timeoutMs = requested != null && requested > 0 ? requested.clamp(1000, 60000) : 60000;
    final request = LiveRequest.custom(
      method: method,
      url: Uri.parse(url),
      headers: headers,
      body: encoded,
      contentType: contentType,
      timeout: Duration(milliseconds: timeoutMs),
    );
    final response = await _http.send(request);
    final binary = settings['binary'] == true;
    final responseBody = binary ? response.bodyBytes : response.text;
    final responseMap = <String, Object?>{
      'statusCode': response.statusCode,
      'statusMessage': '',
      'headers': response.headers,
      'body': responseBody,
    };
    return {'response': responseMap, 'body': responseBody};
  }

  /// Stops the engines; the transport is shared and outlives the runtime.
  Future<void> dispose() async {
    _generation++;
    final old = _instances;
    _instances = const [];
    for (final instance in old) {
      await instance.dispose();
    }
  }

  static bool _isUrl(String value) => value.startsWith('http://') || value.startsWith('https://');
}

List<Object?> _list(Object? value) => value is List ? value : const [];

/// The metadata a script's `musicInfo` carries.
Map<String, Object?> lxMusicInfo(audio.MusicTrack track, {Iterable<String> qualitys = const []}) {
  final hash = '${track.metadata['hash'] ?? ''}';
  final hashes = track.metadata['hashes'];
  return {
    'songmid': track.id,
    'songId': track.id,
    'name': track.title,
    'singer': track.artist,
    'albumName': track.album,
    'source': track.sourceId,
    if (track.albumId != null && track.albumId!.isNotEmpty) 'albumId': track.albumId,
    if (hash.isNotEmpty) 'hash': hash,
    if (hashes is Map) 'hashes': hashes,
    for (final key in const ['albumId', 'albumMid', 'mediaMid', 'songId'])
      if (track.metadata[key] != null && '${track.metadata[key]}'.isNotEmpty) key: track.metadata[key],
    if (track.duration != null) 'interval': track.duration!.inSeconds,
    'types': [
      for (final quality in qualitys)
        {'type': quality, if (hashes is Map && hashes[quality] != null) 'hash': '${hashes[quality]}'},
    ],
  };
}

/// The lx runtime over the imported scripts.
@Riverpod(keepAlive: true)
LxScriptRuntime lxScriptRuntime(Ref ref) {
  final runtime = LxScriptRuntime(transport: ref.watch(networkFactoryProvider).create(profile: ClientProfile.plugin));
  ref.onDispose(runtime.dispose);
  unawaited(runtime.load(ref.read(musicSourcesProvider)));
  ref.listen(musicSourcesProvider, (_, next) => unawaited(runtime.load(next)));
  return runtime;
}
