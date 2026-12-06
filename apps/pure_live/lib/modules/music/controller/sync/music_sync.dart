/// The sync feature's controller: keeps the server address, auth code and
/// sync mode as preferences, owns one client session and answers the
/// server's calls against the module's providers.
library;

import 'dart:async' show StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_net/live_net.dart' show ClientProfile;
import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:media_core_audio/media_core_audio.dart' as audio;
import 'package:pure_live/app/logging/app_log.dart' show appLog;
import 'package:pure_live/app/providers/network/network_providers.dart' show networkFactoryProvider;
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/music/controller/library/music_dislikes.dart' show musicDislikesProvider;
import 'package:pure_live/modules/music/controller/library/music_library.dart'
    show
        MusicLibraryMutationKind,
        MusicLibraryMutationListener,
        musicFavouritesProvider,
        musicLibraryMutationSinkProvider,
        musicRecentProvider;
import 'package:pure_live/modules/music/controller/library/music_playlists.dart'
    show musicPlaylistsProvider, replaceMusicLibraryLists;
import 'package:pure_live/modules/music/controller/settings/music_settings_store.dart' show readMusicPref;
import 'package:pure_live/modules/music/controller/sync/music_sync_client.dart';
import 'package:pure_live/modules/music/controller/sync/music_sync_data.dart';
import 'package:pure_live/shared/network/failure_text.dart' show networkFailureText;

export 'package:pure_live/modules/music/controller/sync/music_sync_client.dart' show MusicSyncStatus;
export 'package:pure_live/modules/music/controller/sync/music_sync_data.dart' show kMusicSyncModes;

/// The preference keys the feature keeps.
const String kMusicSyncHostKey = 'music.sync.host';
const String kMusicSyncAuthCodeKey = 'music.sync.authCode';
const String kMusicSyncModeKey = 'music.sync.mode';

/// The connection history's preference, the reference's `@sync_host_history`.
const String kMusicSyncHostHistoryKey = 'music.sync.hostHistory';

/// The history's cap, the reference's 最多存储20个.
const int kMusicSyncHostHistoryLimit = 20;

/// The module's answer to the reference's sync-mode dialog; the server
/// merges on the viewer's behalf using this choice.
const String kMusicSyncDefaultMode = 'merge_remote_local';

/// What the settings surface watches.
/// The sync's own notes, the ones the settings page names in the viewer's
/// language; an error keeps its raw text in [MusicSyncState.message].
enum MusicSyncNote { forgotKey, invalidAddress }

final class MusicSyncState {
  const MusicSyncState({
    required this.host,
    required this.authCode,
    required this.syncMode,
    required this.status,
    required this.hostHistory,
    this.message,
    this.note,
    this.serverName,
  });

  final String host;
  final String authCode;
  final String syncMode;
  final MusicSyncStatus status;

  /// Addresses used before, newest first, the reference's syncHostHistory.
  final List<String> hostHistory;
  final String? message;

  /// The domain note to name in the viewer's language, in place of a
  /// stored sentence.
  final MusicSyncNote? note;
  final String? serverName;

  MusicSyncState copyWith({
    String? host,
    String? authCode,
    String? syncMode,
    MusicSyncStatus? status,
    List<String>? hostHistory,
    String? message,
    MusicSyncNote? note,
    String? serverName,
  }) => MusicSyncState(
    host: host ?? this.host,
    authCode: authCode ?? this.authCode,
    syncMode: syncMode ?? this.syncMode,
    status: status ?? this.status,
    hostHistory: hostHistory ?? this.hostHistory,
    message: message,
    note: note,
    serverName: serverName ?? this.serverName,
  );
}

/// Coalesces committed library mutations for one event-loop turn, remembers
/// the last pushed MD5s and keeps explicit remote overwrites from echoing.
/// It contains no client or network dependency, so the merge rules stay
/// deterministic and directly testable.
final class MusicSyncMutationCoordinator {
  MusicSyncMutationCoordinator({
    required Object? Function() readLists,
    required Future<String> Function() readDislikes,
    required Future<void> Function(Object? lists, String? dislikes) push,
  }) {
    _readLists = readLists;
    _readDislikes = readDislikes;
    _push = push;
  }

  late final Object? Function() _readLists;
  late final Future<String> Function() _readDislikes;
  late final Future<void> Function(Object? lists, String? dislikes) _push;
  Timer? _timer;
  bool Function()? _canPush;
  bool _listsDirty = false;
  bool _dislikesDirty = false;
  int _listRevision = 0;
  int _dislikeRevision = 0;
  bool _flushing = false;
  bool _flushAgain = false;
  String? _listBaseline;
  String? _dislikeBaseline;
  int _suppressDepth = 0;
  int _epoch = 0;
  int _overwriteRevision = 0;

  /// Records a committed mutation and schedules one merged flush.
  void handleMutation(MusicLibraryMutationKind kind, {required bool Function() canPush}) {
    _markDirty(kind);
    _canPush = canPush;
    if (_suppressDepth > 0) return;
    _scheduleFlush();
  }

  void _scheduleFlush() {
    final predicate = _canPush;
    if (predicate == null || _timer != null) return;
    _timer = Timer(Duration.zero, () {
      final current = _canPush;
      _timer = null;
      _canPush = null;
      if (current != null) unawaited(flush(canPush: current));
    });
  }

  /// Marks a manual push without scheduling another timer.
  void markChanged(MusicLibraryMutationKind kind) => _markDirty(kind);

  void _markDirty(MusicLibraryMutationKind kind) {
    switch (kind) {
      case MusicLibraryMutationKind.lists:
        _listsDirty = true;
        _listRevision++;
      case MusicLibraryMutationKind.dislikes:
        _dislikesDirty = true;
        _dislikeRevision++;
    }
    if (_flushing) _flushAgain = true;
  }

  /// Pushes only dirty snapshots whose MD5 differs from the last push.
  Future<void> flush({required bool Function() canPush}) async {
    if (_flushing) {
      _flushAgain = true;
      _canPush = canPush;
      return;
    }
    _flushing = true;
    final epoch = _epoch;
    final overwriteRevision = _overwriteRevision;
    try {
      do {
        _flushAgain = false;
        _timer?.cancel();
        _timer = null;
        _canPush = null;
        final listsDirty = _listsDirty;
        final dislikesDirty = _dislikesDirty;
        if ((!listsDirty && !dislikesDirty) || _suppressDepth > 0 || !canPush()) continue;

        Object? lists;
        String? dislikes;
        int? listRevision;
        int? dislikeRevision;
        if (listsDirty) {
          listRevision = _listRevision;
          final snapshot = _readLists();
          if (_listBaseline != musicSyncMd5Of(snapshot)) lists = snapshot;
        }
        if (dislikesDirty) {
          dislikeRevision = _dislikeRevision;
          final snapshot = await _readDislikes();
          if (_dislikeBaseline != musicSyncMd5Of(snapshot)) dislikes = snapshot;
        }
        if (_suppressDepth > 0 || !canPush()) continue;

        if (lists != null || dislikes != null) {
          try {
            await _push(lists, dislikes);
          } on Object {
            continue;
          }
          if (epoch == _epoch && overwriteRevision == _overwriteRevision) {
            if (lists != null) _listBaseline = musicSyncMd5Of(lists);
            if (dislikes != null) _dislikeBaseline = musicSyncMd5Of(dislikes);
            if (listRevision == _listRevision) _listsDirty = false;
            if (dislikeRevision == _dislikeRevision) _dislikesDirty = false;
          }
        } else if (epoch == _epoch && overwriteRevision == _overwriteRevision) {
          if (listRevision == _listRevision) _listsDirty = false;
          if (dislikeRevision == _dislikeRevision) _dislikesDirty = false;
        }
      } while (_flushAgain && _suppressDepth == 0);
    } on Object catch (error) {
      // The snapshots read the live providers; a controller disposed
      // mid-flush or an unsaved rules snapshot throws here. The dirty flags
      // stay set, the next schedule retries, and every caller of flush
      // rides unawaited — an escaped throw would be an unhandled zone error.
      appLog.forCategory('music.sync').warning('flush failed', fields: {'error': '$error'});
    } finally {
      _flushing = false;
    }
  }

  /// Runs a remote overwrite while delaying local push scheduling. Categories
  /// edited during the overwrite retain their dirty state and publish afterwards.
  Future<void> overwrite(Future<void> Function() action) async {
    final epoch = _epoch;
    final listRevision = _listRevision;
    final dislikeRevision = _dislikeRevision;
    _overwriteRevision++;
    _suppressDepth++;
    _cancelPending();
    var completed = false;
    try {
      await action();
      completed = true;
    } finally {
      _suppressDepth--;
      if (_suppressDepth == 0) {
        if (completed && epoch == _epoch) {
          if (listRevision == _listRevision) {
            _listBaseline = musicSyncMd5Of(_readLists());
            _listsDirty = false;
          }
          if (dislikeRevision == _dislikeRevision) {
            _dislikeBaseline = musicSyncMd5Of(await _readDislikes());
            _dislikesDirty = false;
          }
        }
        if (_listsDirty || _dislikesDirty) _scheduleFlush();
      }
    }
  }

  /// Forgets previous delivery baselines while retaining committed local work
  /// for the next connected session.
  void reset() {
    _epoch++;
    _timer?.cancel();
    _timer = null;
    _canPush = null;
    _listBaseline = null;
    _dislikeBaseline = null;
  }

  void _cancelPending() {
    _timer?.cancel();
    _timer = null;
  }
}

/// The sync session's controller.
final class MusicSyncController extends Notifier<MusicSyncState> {
  MusicSyncClient? _client;
  int _connectionGeneration = 0;
  Future<void> _remoteWriteTail = Future<void>.value();
  late MusicSyncMutationCoordinator _mutations;

  /// The live client's status pipe; cancelled with the client itself in
  /// [_teardown], so a replaced session leaves no listening tail.
  StreamSubscription<MusicSyncStatus>? _statusSubscription;
  MusicLibraryMutationListener? _mutationListener;

  @override
  MusicSyncState build() {
    _mutations = MusicSyncMutationCoordinator(
      readLists: _localListData,
      readDislikes: _dislikeRules,
      push: _pushSnapshots,
    );
    final listener = _mutationListener ??= _handleLibraryMutation;
    final sink = ref.read(musicLibraryMutationSinkProvider.notifier)..register(listener);
    ref.onDispose(() {
      _connectionGeneration++;
      _mutations.reset();
      sink.unregister(listener);
      unawaited(_teardown());
    });
    return MusicSyncState(
      // The facade, not the bare store: a closed store reads as "not
      // stored" instead of throwing through this build (the _readHostHistory
      // below already does).
      host: readMusicPref(kMusicSyncHostKey) ?? '',
      authCode: readMusicPref(kMusicSyncAuthCodeKey) ?? '',
      syncMode: _readMode(),
      status: MusicSyncStatus.idle,
      hostHistory: _readHostHistory(),
    );
  }

  String _readMode() {
    final stored = readMusicPref(kMusicSyncModeKey);
    return kMusicSyncModes.contains(stored) ? stored! : kMusicSyncDefaultMode;
  }

  /// Saves the server address.
  Future<void> setHost(String host) async {
    state = state.copyWith(host: host);
    try {
      await StoragePrefs.setString(kMusicSyncHostKey, host.trim());
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Saves the auth code.
  Future<void> setAuthCode(String code) async {
    state = state.copyWith(authCode: code);
    try {
      await StoragePrefs.setString(kMusicSyncAuthCodeKey, code.trim());
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Saves the answer to the reference's sync-mode dialog.
  Future<void> setSyncMode(String mode) async {
    if (!kMusicSyncModes.contains(mode)) return;
    state = state.copyWith(syncMode: mode);
    try {
      await StoragePrefs.setString(kMusicSyncModeKey, mode);
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// The stored connection history; anything not a string list reads as
  /// empty, a damaged store must not break the pane.
  List<String> _readHostHistory() {
    try {
      final raw = StoragePrefs.getString(kMusicSyncHostHistoryKey);
      if (raw == null || raw.isEmpty) return const [];
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final entry in decoded)
          if (entry is String) entry,
      ];
    } on Object {
      // jsonDecode throws FormatException, but a closed store can throw
      // anything — the same reason every other read here goes through
      // readMusicPref. The build's comment promises this never throws
      // through build.
      return const [];
    }
  }

  /// Records an address at connect time, the reference's add-on-enable:
  /// a duplicate stays where it is (the reference returns early), newest
  /// first, at most twenty kept.
  Future<void> _recordHostHistory(String host) async {
    final history = musicSyncNextHostHistory(state.hostHistory, host);
    if (identical(history, state.hostHistory)) return;
    state = state.copyWith(hostHistory: history);
    try {
      await StoragePrefs.setString(kMusicSyncHostHistoryKey, jsonEncode(history));
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Drops one address from the history.
  Future<void> removeHostHistory(int index) async {
    if (index < 0 || index >= state.hostHistory.length) return;
    final history = [...state.hostHistory]..removeAt(index);
    state = state.copyWith(hostHistory: history);
    try {
      await StoragePrefs.setString(kMusicSyncHostHistoryKey, jsonEncode(history));
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  /// Disconnects and forgets the stored key, so the next connect re-auths
  /// with the code.
  Future<void> forgetKey() async {
    await musicSyncWriteKeyInfo(null);
    // copyWith clears by assignment; passing null is deliberate.
    // ignore: avoid_redundant_argument_values
    state = state.copyWith(serverName: null, note: MusicSyncNote.forgotKey);
  }

  /// Connects, auths, opens the socket and wires the handlers.
  Future<void> connect() async {
    final generation = ++_connectionGeneration;
    _mutations.reset();
    await _teardown();
    if (generation != _connectionGeneration) return;
    final address = MusicSyncAddress.parse(state.host);
    if (address == null) {
      state = state.copyWith(status: MusicSyncStatus.failed, note: MusicSyncNote.invalidAddress);
      return;
    }
    // The reference records the address the moment sync is switched on,
    // whether or not the connection then succeeds.
    unawaited(_recordHostHistory(state.host.trim()));
    final http = ref.read(networkFactoryProvider).create(profile: ClientProfile.api);
    final client = MusicSyncClient(http: http, deviceName: musicSyncDeviceName());
    _client = client;
    _statusSubscription = client.status.listen(
      (status) {
        if (_client != client) return;
        state = state.copyWith(status: status);
        if (status == MusicSyncStatus.connected) {
          unawaited(_mutations.flush(canPush: () => _canPushForGeneration(generation)));
        }
      },
      // A dead status stream leaves the settings row on its last state
      // (the playback engine streams' same net).
      onError: (Object error) {
        appLog.forCategory('music.sync').warning('the sync status stream failed', fields: {'error': '$error'});
      },
    );
    _registerHandlers(client, generation);
    bool isCurrent() => generation == _connectionGeneration && _client == client;
    try {
      await client.readServerId(address);
      if (!isCurrent()) {
        await client.dispose();
        return;
      }
      final keyInfo = await client.auth(address, state.authCode, musicSyncReadKeyInfo());
      if (!isCurrent()) {
        await client.dispose();
        return;
      }
      await musicSyncWriteKeyInfo(keyInfo);
      if (!isCurrent()) {
        await client.dispose();
        return;
      }
      await client.connect(address, keyInfo);
      if (isCurrent()) {
        state = state.copyWith(
          status: MusicSyncStatus.connected,
          serverName: keyInfo.serverName,
          // copyWith clears by assignment; passing null is deliberate.
          // ignore: avoid_redundant_argument_values
          message: null,
          // The note clears the same way — null is the deliberate value.
          // ignore: avoid_redundant_argument_values
          note: null,
        );
      } else {
        await client.dispose();
      }
    } on Object catch (error) {
      if (isCurrent()) {
        state = state.copyWith(status: MusicSyncStatus.failed, message: musicSyncFailureText(error));
        await _teardown();
      } else {
        await client.dispose();
      }
    }
  }

  /// Closes the session.
  Future<void> disconnect() async {
    final generation = ++_connectionGeneration;
    _mutations.reset();
    await _teardown();
    if (generation == _connectionGeneration) state = state.copyWith(status: MusicSyncStatus.idle);
  }

  void _registerHandlers(MusicSyncClient client, int generation) {
    client
      ..registerHandler(
        'getEnabledFeatures',
        (args) => <String, Object?>{
          'list': <String, Object?>{'skipSnapshot': false},
          'dislike': <String, Object?>{'skipSnapshot': false},
        },
      )
      ..registerHandler('finished', (args) => null)
      // The next registrations answer the server's pull-based sync calls.
      ..registerPushHandler(
        'onListSyncAction',
        (args) => _enqueueRemoteWrite(generation, () => _applyListAction(args.firstOrNull, generation: generation)),
      )
      ..registerHandler('list_sync_get_md5', (args) => musicSyncMd5Of(_localListData()))
      ..registerHandler('list_sync_get_sync_mode', (args) => state.syncMode)
      ..registerHandler('list_sync_get_list_data', (args) => _localListData())
      ..registerHandler(
        'list_sync_set_list_data',
        (args) => _enqueueRemoteWrite(generation, () => _overwriteLocalLists(args.firstOrNull, generation: generation)),
      )
      ..registerHandler('list_sync_finished', (args) => null)
      // --- dislike ---
      ..registerPushHandler(
        'onDislikeSyncAction',
        (args) => _enqueueRemoteWrite(generation, () => _applyDislikeAction(args.firstOrNull, generation: generation)),
      )
      ..registerHandler('dislike_sync_get_md5', (args) async => musicSyncMd5Of(await syncDislikeRules()))
      ..registerHandler('dislike_sync_get_sync_mode', (args) => state.syncMode)
      ..registerHandler('dislike_sync_get_list_data', (args) => syncDislikeRules())
      ..registerHandler(
        'dislike_sync_set_list_data',
        (args) =>
            _enqueueRemoteWrite(generation, () => _storeRemoteDislikeRules(args.firstOrNull, generation: generation)),
      )
      ..registerHandler('dislike_sync_finished', (args) => null);
  }

  /// The module's list data in the reference's shape.
  Map<String, Object?> _localListData() => musicSyncListDataFromState(
    ref.read(musicRecentProvider),
    ref.read(musicFavouritesProvider),
    ref.read(musicPlaylistsProvider),
  );

  Future<void> _enqueueRemoteWrite(int generation, Future<void> Function() action) {
    final result = _remoteWriteTail.then((_) async {
      if (generation != _connectionGeneration) return;
      await action();
    });
    _remoteWriteTail = result.catchError((Object _) {});
    return result;
  }

  Future<void> applyRemoteListData(Object? listData) => _overwriteLocalLists(listData);

  Future<void> applyRemoteDislikeRules(Object? rules) => _storeRemoteDislikeRules(rules);

  Future<void> _overwriteLocalLists(Object? listData, {int? generation}) => _mutations.overwrite(() async {
    if (generation != null && generation != _connectionGeneration) return;
    if (listData is! Map) throw const FormatException('list data overwrite must be an object');
    final decoded = musicSyncApplyListData(listData);
    final saved = await replaceMusicLibraryLists(
      ref,
      recent: decoded.recent,
      favourites: decoded.favourites,
      playlists: decoded.playlists,
      notify: false,
    );
    if (!saved) throw StateError('music library overwrite was not saved');
    if (generation != null && generation != _connectionGeneration) return;
  });

  Iterable<audio.MusicTrack> _knownTracks() sync* {
    yield* ref.read(musicRecentProvider);
    yield* ref.read(musicFavouritesProvider);
    for (final playlist in ref.read(musicPlaylistsProvider)) {
      yield* playlist.tracks;
    }
  }

  Future<String> syncDislikeRules() => _dislikeRules();

  Future<String> _dislikeRules() async {
    final controller = ref.read(musicDislikesProvider.notifier);
    final rules = controller.lxRules(_knownTracks());
    if (!await controller.replaceRemoteRules(rules, notify: false)) {
      throw StateError('dislike rules snapshot was not saved');
    }
    return rules;
  }

  Future<void> _storeRemoteDislikeRules(Object? rules, {int? generation}) => _mutations.overwrite(() async {
    if (generation != null && generation != _connectionGeneration) return;
    if (rules is! String) throw const FormatException('dislike rules overwrite must be a string');
    if (!await ref.read(musicDislikesProvider.notifier).replaceRemoteRules(rules, notify: false)) {
      throw StateError('dislike rules overwrite was not saved');
    }
  });

  /// The reference's list actions arrive as `{action, data}` maps; the
  /// overwrite form replaces the module's lists wholesale. The fine-grained
  /// per-list actions are not produced by the module's own editing surface,
  /// so they are honoured as full refreshes.
  Future<void> _applyListAction(Object? action, {required int generation}) async {
    if (action is! Map) return;
    final data = action['data'];
    if (action['action'] == 'list_data_overwrite') {
      await _overwriteLocalLists(data, generation: generation);
    }
  }

  Future<void> _applyDislikeAction(Object? action, {required int generation}) async {
    if (action is! Map) return;
    if (action['action'] == 'dislike_data_overwrite') {
      await _storeRemoteDislikeRules(action['data'], generation: generation);
    }
  }

  Future<void> _teardown() async {
    unawaited(_statusSubscription?.cancel() ?? Future<void>.value());
    _statusSubscription = null;
    final client = _client;
    _client = null;
    if (client != null) await client.dispose();
  }

  void _handleLibraryMutation(MusicLibraryMutationKind kind) {
    final generation = _connectionGeneration;
    _mutations.handleMutation(kind, canPush: () => _canPushForGeneration(generation));
  }

  bool _canPushForGeneration(int generation) {
    final client = _client;
    return generation == _connectionGeneration && client != null && identical(client, _client) && client.isConnected;
  }

  Future<void> _pushSnapshots(Object? lists, String? dislikes) async {
    final client = _client;
    final generation = _connectionGeneration;
    if (!_canPushForGeneration(generation) || client == null) {
      throw Exception(t.music.syncErrorDisconnected);
    }
    if (lists != null) {
      await client.call('onListSyncAction', [
        <String, Object?>{'action': 'list_data_overwrite', 'data': lists},
      ]);
    }
    if (dislikes != null) {
      await client.call('onDislikeSyncAction', [
        <String, Object?>{'action': 'dislike_data_overwrite', 'data': dislikes},
      ]);
    }
  }

  /// Pushes the module's current lists at the server immediately, subject to
  /// the same connection and snapshot guards as coalesced local edits.
  void pushListsChanged() {
    final generation = _connectionGeneration;
    _mutations.markChanged(MusicLibraryMutationKind.lists);
    unawaited(_mutations.flush(canPush: () => _canPushForGeneration(generation)));
  }

  /// Pushes the module's unified LX dislike rules at the server.
  void pushDislikesChanged() {
    final generation = _connectionGeneration;
    _mutations.markChanged(MusicLibraryMutationKind.dislikes);
    unawaited(_mutations.flush(canPush: () => _canPushForGeneration(generation)));
  }
}

/// The sync session.
final musicSyncProvider = NotifierProvider<MusicSyncController, MusicSyncState>(MusicSyncController.new);

/// The next connection history for a used address, the reference's
/// addSyncHostHistory: a duplicate leaves the list untouched; a new address
/// goes to the front, and at most [kMusicSyncHostHistoryLimit] survive.
List<String> musicSyncNextHostHistory(List<String> history, String host) {
  if (host.isEmpty || history.contains(host)) return history;
  final next = [host, ...history];
  return next.length > kMusicSyncHostHistoryLimit ? next.sublist(0, kMusicSyncHostHistoryLimit) : next;
}

/// The line the settings row shows for a failed connect. Our own throws
/// carry localized sentences under the "Exception: " prefix — strip the
/// prefix and keep the sentence. Anything else is a transport diagnostic,
/// so the shared network mapper translates the shapes it knows and keeps
/// the raw line as the fallback.
String musicSyncFailureText(Object error) {
  final line = error.toString();
  const prefix = 'Exception: ';
  if (line.startsWith(prefix)) return line.substring(prefix.length);
  return networkFailureText(error);
}
