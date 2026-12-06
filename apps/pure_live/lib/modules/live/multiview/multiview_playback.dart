import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:desen_ui/desen_ui.dart' show DsStatus, showDsToast;
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderFamily;
import 'package:live_sites/live_sites.dart';
import 'package:media_core/media_core.dart';
import 'package:media_core_live/media_core_live.dart';
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart' show Translations, t;
import 'package:pure_live/modules/live/favorites/favorites.dart';
import 'package:pure_live/modules/live/multiview/multiview_controller.dart' show multiviewPaneCapOf, multiviewProvider;
import 'package:pure_live/shared/player/player_teardown.dart' show silencePlayer;
import 'package:pure_live/shared/rooms/auto_room_switch.dart';

/// Where one pane's session stands.
enum MultiviewPaneStage {
  /// The room is being resolved and its first stream opened.
  opening,

  /// An engine is attached and the picture is in the tree.
  playing,

  /// The room or its stream could not be opened.
  failed,
}

/// One pane's playback as the page reads it: the room, the engine's handle
/// (what `MediaPlayerView` draws), the site's quality and line catalogue
/// behind it, the transport facts the controls read, and where the session
/// stands.
typedef MultiviewPanePlayback = ({
  int slot,
  String identity,
  LiveRoom? room,
  MultiviewPaneStage stage,
  PlayerHandle? handle,
  String? error,
  String? siteMessage,
  List<LivePlayQuality> qualities,
  LivePlayQuality? quality,
  bool switching,
  List<LivePlayLine> lines,
  int lineIndex,
  bool paused,
  double volume,
  bool audible,
});

/// The wall's sessions: one playback per assigned pane, the pane that owns
/// the sound, whether every pane is muted, whether the wall is on screen,
/// and the wall-level quality economizer (in the record so a toggle reaches
/// the toolbar's HD badge and menu checks — a field left out made every
/// publish equal to the last and the UI read stale until a pane moved).
typedef MultiviewPlaybackState = ({
  bool active,
  bool allMuted,
  int? selected,
  Map<int, MultiviewPanePlayback> panes,
  bool pendingRestore,
  bool autoLowQuality,
});

/// A failed pane's words. The site's own verdict is the one thing a pane
/// quotes as-is — it is the platform's answer, often the only truth about
/// why a room will not open. The pane's own open-path diagnostics and the
/// engine's failure codes are a log's vocabulary: they map to sentences, and
/// anything unknown falls to the generic failure line rather than a raw dump
/// a viewer cannot read.
String paneFailureText(MultiviewPanePlayback pane, Translations t) {
  final site = pane.siteMessage?.trim();
  if (site != null && site.isNotEmpty) return site;
  return switch (pane.error) {
    'the site has no playback capability' => t.multiview.paneNoCapability,
    'the room has nothing to play' => t.multiview.paneNothingToPlay,
    _ => t.multiview.paneFailed,
  };
}

/// The playback facts the wall's arrangement and toolbar depend on.
///
/// Transport and line changes stay in each pane's subscription, so one pane
/// moving does not rebuild its siblings.
@immutable
final class MultiviewPlaybackShell {
  MultiviewPlaybackShell({required this.selected, required this.allMuted, required Map<int, LiveRoom?> rooms})
    : rooms = Map.unmodifiable(rooms);

  final int? selected;
  final bool allMuted;
  final Map<int, LiveRoom?> rooms;

  @override
  bool operator ==(Object other) =>
      other is MultiviewPlaybackShell &&
      selected == other.selected &&
      allMuted == other.allMuted &&
      rooms.length == other.rooms.length &&
      rooms.entries.every((entry) => other.rooms.containsKey(entry.key) && other.rooms[entry.key] == entry.value);

  @override
  int get hashCode => Object.hash(
    selected,
    allMuted,
    Object.hashAllUnordered(rooms.entries.map((entry) => Object.hash(entry.key, entry.value))),
  );
}

/// The walls' playback owner.
///
/// One `LivePlaybackController` per assigned pane, all over the room's own
/// site lines; every pane plays, and only the selected one is unmuted. Each
/// pane keeps its own quality, line and volume: the selected pane's controls
/// switch them, the wall-level switches mute or pause every pane at once.
/// The page says when it is on screen: leaving it releases every engine (a
/// branch keeps its widgets, so disposal alone would not), coming back opens
/// the wall's rooms again. The arrangement itself stays in
/// [multiviewProvider]; this controller only follows it.
class MultiviewPlaybackController extends Notifier<MultiviewPlaybackState> {
  final List<_PaneSession> _sessions = [];
  final Map<String, LiveRoom> _knownRooms = {};
  bool _active = false;
  bool _autoLowQuality = true;

  /// A departure [deferDeactivate] asked for, waiting one event-loop turn so
  /// it does not publish into the frame its page is being torn down in.
  Timer? _pendingDeactivate;

  /// Marks the wall off screen, the way a dying page must: the ask arrives
  /// from dispose, where a publish could trip the build-phase guard, so it
  /// waits one event-loop turn. A page arriving in that turn (a same-frame
  /// branch swap, say) cancels it via [setActive] instead of being released
  /// by the page that just left — the old page's late word never lands.
  void deferDeactivate() {
    _pendingDeactivate?.cancel();
    _pendingDeactivate = Timer(Duration.zero, () {
      _pendingDeactivate = null;
      setActive(active: false);
    });
  }

  /// Caches [room] metadata so picks from search, popular or links display
  /// their title and cover immediately before `getRoom` resolves.
  void rememberRoom(LiveRoom room) {
    _knownRooms[room.ref.identityKey] = room;
    _evictKnownRooms();
  }

  /// The cache holds one entry per room ever picked — a whole-session run
  /// can walk hundreds — so past a generous bound the oldest entries
  /// nothing points at go first, in insertion order. Entries the wall or a
  /// live session still names stay: their panes re-open from them.
  void _evictKnownRooms() {
    const bound = 128;
    if (_knownRooms.length <= bound) return;
    final wall = ref.read(multiviewProvider);
    final held = <String>{...wall.slots.whereType<String>(), ..._sessions.map((session) => session.identity)};
    for (final identity in _knownRooms.keys.toList()) {
      if (_knownRooms.length <= bound) break;
      if (held.contains(identity)) continue;
      _knownRooms.remove(identity);
    }
  }

  /// Returns previously remembered metadata for [identity], if any.
  LiveRoom? knownRoom(String? identity) => identity == null ? null : _knownRooms[identity];

  /// Toggles automatic lower quality for non-focused panes on crowded walls.
  void toggleAutoLowQuality() {
    _autoLowQuality = !_autoLowQuality;
    _publish();
  }

  /// The panes' room reservations: one wall, so a pane's automatic switch
  /// never lands on a room another pane already holds.
  final AutoRoomSwitchGroup _autoSwitchGroup = AutoRoomSwitchGroup();

  /// Whether this visit already answered the restore ask: a wall that was
  /// saved asks once on arrival, and the answer governs the whole visit.
  bool _restoreDecided = false;
  bool _allMuted = false;
  bool _globalMuted = false;
  int? _selected;

  /// Whether this visit's first look at a ready wall has happened, and what
  /// it found: the ask belongs to the wall the document kept on arrival, so
  /// a room a viewer assigns on an empty visit opens straight away instead
  /// of being asked about as if it were the document's own.
  bool _arrivalSeen = false;
  bool _savedAtArrival = false;

  /// Whether a decline is walking the saved slots clear: each clear lands
  /// in this controller through the wall's own stream, and the slots still
  /// standing are the ones the viewer just refused — they must not open.
  bool _declining = false;

  @override
  MultiviewPlaybackState build() {
    _globalMuted = ref.read(playbackSettingsProvider).globalMute;
    ref.listen(playbackSettingsProvider.select((settings) => settings.globalMute), (previous, next) {
      if (previous == next) return;
      _globalMuted = next;
      if (_active) _applyFocus();
      _publish();
    });
    ref.listen(playerProxyProvider, (previous, next) {
      if (previous == next) return;
      _applyStoredEngineOptions();
    });
    ref.listen(playbackSettingsProvider.select((settings) => settings.hardwareDecoding), (previous, next) {
      if (previous == next) return;
      _applyStoredEngineOptions();
    });
    ref.listen(playerTuningProvider, (previous, next) {
      if (previous == next) return;
      unawaited(_applyTuning(previous, next));
    });
    ref.listen(multiviewProvider, (previous, next) {
      if (_active) _sync();
    });
    ref.listen(followsProvider.select((state) => state.rooms), (previous, next) {
      if (_active) _sync();
    });
    // A flip of the follow-walking switch restarts every pane's round, so
    // nothing the panes tried under the old choice is skipped or retried.
    ref.listen(autoRoomSwitchProvider, (previous, next) {
      if (previous == next) return;
      for (final session in [..._sessions]) {
        session.autoSwitch?.restart();
      }
    });
    // The deferred deactivate is part of the release: a timer surviving
    // into the next notifier would press its stale word on the new wall.
    ref.onDispose(() {
      _pendingDeactivate?.cancel();
      _releaseAll();
    });
    // A rebuild (a dependency the kernel or the presentation chain rewrote)
    // disposes the sessions and publishes the blank state below — while the
    // page on top is still active. The page's own `setActive` would early
    // -return on the unchanged flag, so the wall has to wake itself: one
    // deferred sync re-opens the panes it just lost.
    if (_active) Timer.run(_sync);
    return (
      active: _active,
      allMuted: false,
      selected: null,
      panes: const <int, MultiviewPanePlayback>{},
      pendingRestore: false,
      autoLowQuality: _autoLowQuality,
    );
  }

  /// Tells the wall whether it is on screen; leaving releases every engine,
  /// returning opens the rooms again. The mute-all switch is a visit's
  /// choice, so a return starts with sound.
  void setActive({required bool active}) {
    if (active) {
      // A page coming back cancels a departure still waiting to land: the
      // dying page's ask is one event-loop turn behind, and honoring it
      // would release the wall the fresh page just woke.
      _pendingDeactivate?.cancel();
      _pendingDeactivate = null;
    }
    if (_active == active) return;
    _active = active;
    if (active) {
      _arrivalSeen = false;
      _savedAtArrival = false;
      _sync();
      return;
    }
    _releaseAll();
    _allMuted = false;
    // The restore answer is a session's, not a visit's: resetting it here
    // re-asked the same saved document on every return, and only the
    // viewer's own decline (which clears the document) ends the asking.
    _arrivalSeen = false;
    _savedAtArrival = false;
    _publish();
  }

  /// Opens the wall the document saved: the ask's yes.
  void acceptRestoreWall() {
    if (_restoreDecided) return;
    _restoreDecided = true;
    _publish();
    _sync();
  }

  /// Blanks the wall for this visit and clears the saved document: the
  /// ask's no. A wall the viewer builds now saves as usual.
  Future<void> declineRestoreWall() async {
    if (_restoreDecided) return;
    _restoreDecided = true;
    _declining = true;
    var failed = false;
    try {
      final wall = ref.read(multiviewProvider);
      final controller = ref.read(multiviewProvider.notifier);
      for (var index = 0; index < wall.slots.length; index++) {
        if (wall.slots[index] == null) continue;
        try {
          await controller.clearSlot(index);
        } on Object catch (error) {
          // One slot's store write failing must not strand the walk half
          // done: the remaining slots still go, and the refused one reports
          // below instead of quietly keeping rooms the viewer declined.
          failed = true;
          appLog
              .forCategory('multiview')
              .warning('restore decline slot clear failed', fields: {'slot': '$index', 'error': '$error'});
        }
      }
    } finally {
      _declining = false;
      // The walk awaited a store write per occupied slot; a teardown under
      // it (the kernel provider rebuilds on every module switch) leaves no
      // notifier to read or publish into — the touches below would throw
      // out of the bare async verb into the zone (_sync's own gate is the
      // rule). A genuine failure above still propagates; only the dead-ref
      // touches are skipped.
      if (failed && ref.mounted) {
        // A slot whose write was refused still holds its room: the decision
        // goes back to undecided and the refused panes' sessions go with
        // it, so the ask returns over the survivors instead of a
        // half-blanked wall opening rooms the viewer just declined — what
        // this finally's old comment promised, and what the code did not
        // do.
        _restoreDecided = false;
        final wall = ref.read(multiviewProvider);
        final stillHeld = {
          for (var index = 0; index < wall.slots.length; index++)
            if (wall.slots[index] != null) index,
        };
        [..._sessions.where((session) => stillHeld.contains(session.slot))].forEach(_release);
      }
      if (ref.mounted) {
        _publish();
        _sync();
      }
    }
  }

  /// Picks the pane whose sound plays; every other pane is muted. A tap on
  /// a small pane of the 1+3 wall promotes it: it takes the large place's
  /// quality, and the pane it displaced falls back to its lowest tier —
  /// the reference's promote, so a raise never means two refetches of the
  /// same tier.
  void select(int slot, {bool promote = false}) {
    if (_selected == slot) return;
    if (!_sessions.any((session) => session.slot == slot)) return;
    final previous = _selected;
    _selected = slot;
    _applyFocus();
    _publish();
    if (promote && previous != null && ref.read(multiviewProvider).layout.isFocus) {
      unawaited(_promoteSwap(previous, slot));
    }
  }

  /// Reopens every active pane (or failed ones) on the wall.
  Future<void> retryAll() async {
    final slots = [for (final session in _sessions) session.slot];
    for (final slot in slots) {
      unawaited(retry(slot));
    }
  }

  Future<void> _promoteSwap(int from, int to) async {
    final leaving = _sessionOf(from);
    final entering = _sessionOf(to);
    if (leaving == null || entering == null) return;
    final raised = leaving.quality;
    if (raised != null) {
      // The fall waits for a landed raise: a pane still opening or already
      // mid-switch answers "fine" without moving (the guard treats any
      // not-playing session as done), and a raise that finds no lines fails.
      // Downgrading the donor on either would blur the old picture for
      // nothing.
      final target = _sessionOf(to);
      final ready = target != null && !target.switching && target.stage == MultiviewPaneStage.playing;
      if (!ready || !await selectQuality(to, raised)) return;
    }
    // The donor's seat may have changed hands while the raise dialled (an
    // auto switch, a manual replace): the downgrade belongs to the leaving
    // session's picture — applying it to whoever plays the slot now would
    // pin a stranger's room at a catalogue it never chose.
    if (leaving.disposed || _sessionOf(from) != leaving) return;
    final qualities = leaving.qualities;
    if (qualities.isEmpty) return;
    final lowest =
        qualities[preferredQualityIndex(qualities.map((quality) => quality.label), kPreferredResolutionChoices.last)];
    await selectQuality(from, lowest);
  }

  /// Opens [slot] again after a failure, at the volume the pane held.
  Future<void> retry(int slot) async {
    final session = _sessionOf(slot);
    if (session == null) return;
    final room = session.room;
    final identity = session.identity;
    final volume = session.volume;
    _release(session);
    if (!_active) return;
    final fresh = _PaneSession(slot: slot, identity: identity, volume: volume)..room = room;
    _attachAutoSwitch(fresh);
    _sessions.add(fresh);
    _ensureSelection();
    _publish();
    await _open(fresh, room);
  }

  /// Plays [quality] in [slot], refetching that quality's plan; the old
  /// stream keeps playing until the new lines resolve. False when the new
  /// quality could not be read — the pane keeps its current stream.
  Future<bool> selectQuality(int slot, LivePlayQuality quality) async {
    final session = _sessionOf(slot);
    if (session == null) return true;
    if (session.switching || session.quality == quality || session.stage != MultiviewPaneStage.playing) {
      return true;
    }
    final playback = session.playback;
    if (playback == null) return true;
    final epoch = ++session.epoch;
    session.switching = true;
    _publish();
    try {
      final lines = await _linesOf(session, quality);
      if (session.disposed || epoch != session.epoch) return true;
      if (lines.isEmpty) return false;
      await playback.play(
        LiveSourceRequest(
          sources: roomSourcesOf(
            lines,
            title: session.room?.content.title,
            artist: session.room?.anchor?.name,
            artUri: session.room?.content.coverUrl,
          ),
          title: session.room?.content.title ?? '',
          allowEngineFallback: true,
          engineOptions: _storedEngineOptions(),
        ),
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
      // The plan commits only once the engine took it: a play that threw
      // leaves the old quality on the badge, the menu and the pane's mark —
      // the old picture they name is still the one playing.
      if (session.disposed || epoch != session.epoch) return true;
      session
        ..quality = quality
        ..lines = lines
        ..lineIndex = 0
        ..paused = false;
      return true;
    } on Object {
      return false;
    } finally {
      if (!session.disposed && epoch == session.epoch) {
        session.switching = false;
        _publish();
      }
    }
  }

  /// Moves [slot] to line [index] of its current plan.
  Future<void> selectLine(int slot, int index) async {
    final session = _sessionOf(slot);
    final playback = session?.playback;
    if (session == null || playback == null) return;
    if (index < 0 || index >= session.lines.length || index == session.lineIndex) return;
    session.lineIndex = index;
    _publish();
    try {
      await playback.switchLine(index);
    } on Object {
      // A pane the engine refused to switch is not a playback failure.
    }
  }

  /// Pauses or resumes [slot].
  Future<void> togglePause(int slot) async {
    final playback = _sessionOf(slot)?.playback;
    if (playback == null) return;
    try {
      await playback.togglePlayPause();
    } on Object {
      // A pane the engine refused to pause is not a playback failure.
    }
  }

  /// Pauses every playing pane, or resumes the panes it paused.
  Future<void> togglePauseAll() async {
    final playing = [
      for (final session in _sessions)
        if (session.stage == MultiviewPaneStage.playing && session.playback != null) session,
    ];
    if (playing.isEmpty) return;
    final pause = playing.any((session) => !session.paused);
    for (final session in playing) {
      try {
        if (pause && !session.paused) {
          await session.playback?.pause();
        } else if (!pause && session.paused) {
          await session.playback?.resume();
        }
      } on Object {
        // A pane the engine refused to pause is not a playback failure.
      }
    }
  }

  /// Silences every pane, or gives the selected pane its sound back.
  void toggleMuteAll() {
    _allMuted = !_allMuted;
    for (final session in _sessions) {
      unawaited(_applyAudio(session));
    }
    _publish();
  }

  /// Sets [slot]'s volume. While a slider moves ([commit] false) only the
  /// engine hears it, so the wall does not rebuild on every step.
  Future<void> setVolume(int slot, double volume, {bool commit = true}) async {
    final session = _sessionOf(slot);
    if (session == null) return;
    final value = volume.isFinite ? volume.clamp(0.0, 1.0) : 1.0;
    session.volume = value;
    final handle = session.handle;
    if (handle != null && _audible(session)) {
      try {
        await handle.setVolume(value);
      } on Object {
        // A pane the engine refused to change is not a playback failure.
      }
    }
    if (commit) _publish();
  }

  /// Follows the wall's slots and the follows: one session per assigned pane,
  /// unchanged panes keep their engine (a layout switch does not restart them).
  void _sync() {
    // `mounted` covers the deferred re-sync the build schedules: a notifier
    // invalidated and disposed in the same event turn must not reach into
    // ref from the timer.
    if (!_active || !ref.mounted) return;
    final wall = ref.read(multiviewProvider);
    if (!wall.ready) return;
    if (!_arrivalSeen) {
      _arrivalSeen = true;
      _savedAtArrival = wall.slots.any((slot) => slot != null);
    }
    final followed = {for (final room in ref.read(followsProvider).rooms) room.ref.identityKey: room};
    for (final session in [..._sessions]) {
      if (session.slot >= wall.slots.length || wall.slots[session.slot] != session.identity) {
        _release(session);
      }
    }
    // A wall the document saved asks before it opens: opening four streams
    // at once is the reference's own courtesy, and the ask costs nothing —
    // a wall built by hand this visit is not the document's, so it opens
    // straight away, and a decline's remaining slots are going away and
    // never open. The restore honors the same device pane cap the page's
    // assign keeps: a document saved where more panes run would otherwise
    // open engines past what this device answers for — the pile-up the cap
    // exists to prevent. Slots past the cap stay empty (its word).
    final cap = multiviewPaneCapOf(isTv: ref.read(adaptiveDeviceProvider).isTv);
    final saved = [
      for (var slot = 0; slot < wall.slots.length && slot < cap; slot++)
        if (wall.slots[slot] != null && !_sessions.any((session) => session.slot == slot)) slot,
    ];
    if (saved.isNotEmpty && _declining) {
      _publish();
      return;
    }
    if (saved.isNotEmpty && _savedAtArrival && !_restoreDecided && _sessions.isEmpty) {
      _publish();
      return;
    }
    final fresh = <_PaneSession>[];
    for (final slot in saved) {
      final identity = wall.slots[slot];
      if (identity == null) continue;
      final volume = ref.read(playbackSettingsProvider.notifier).volume;
      final session = _PaneSession(slot: slot, identity: identity, volume: volume.clamp(0.0, 1.0));
      _attachAutoSwitch(session);
      _sessions.add(session);
      fresh.add(session);
    }
    _ensureSelection();
    for (final session in fresh) {
      unawaited(_open(session, followed[session.identity] ?? _knownRooms[session.identity]));
    }
    _publish();
  }

  Future<void> _open(_PaneSession session, LiveRoom? known) async {
    final epoch = ++session.epoch;
    bool stale() => session.disposed || epoch != session.epoch;
    try {
      // A remembered room usually saves the resolve — but the direct-add path
      // remembers a placeholder (site and id, no anchor), and pinning it
      // would keep the pane's title and the media session nameless for the
      // whole session. One without an anchor resolves like an unknown room;
      // a lookup that fails still plays on the placeholder's word.
      var room = known;
      if (room == null || (room.anchor?.name.trim().isEmpty ?? true)) {
        try {
          final resolved = await _roomOf(session.identity);
          if (!stale()) room = resolved;
        } on _PaneOpenFailure {
          if (room == null) rethrow;
        }
      }
      if (stale()) return;
      final paneRoom = room!;
      session.room = paneRoom;
      _knownRooms[session.identity] = paneRoom;
      final site = ref.read(sitesProvider).getById(paneRoom.ref.platform);
      final capability = site?.capability<LivePlaybackProvider>();
      if (capability == null) {
        _fail(session, 'the site has no playback capability');
        return;
      }
      session.capability = capability;
      final qualities = await capability
          .getQualities(room: paneRoom)
          .then(
            (answer) => answer.fold((error) => throw _PaneOpenFailure(error.message, error), (qualities) => qualities),
          );
      if (stale()) return;
      session.qualities = qualities;
      final wall = ref.read(multiviewProvider);
      final crowded = _autoLowQuality && wall.slots.whereType<String>().length >= 5;
      final small = (wall.layout.isFocus || crowded) && _selected != null && session.slot != _selected;
      final quality = _pickQuality(qualities, small: small);
      final lines = await _linesOf(session, quality);
      if (stale()) return;
      if (lines.isEmpty) {
        _fail(session, 'the room has nothing to play');
        return;
      }
      session
        ..quality = quality
        ..lines = lines
        ..lineIndex = 0;
      final playback = createRoomPlayback(
        kernel: ref.read(playerKernelProvider),
        onLinesNeeded: () => _refreshLines(session),
      );
      session.playback = playback;
      _wire(session, playback);
      await playback.play(
        LiveSourceRequest(
          sources: roomSourcesOf(
            lines,
            title: paneRoom.content.title,
            artist: paneRoom.anchor?.name,
            artUri: paneRoom.content.coverUrl,
          ),
          title: paneRoom.content.title,
          allowEngineFallback: true,
          engineOptions: _storedEngineOptions(),
        ),
        preferredBackend: ref.read(playerKernelBackendProvider).id,
      );
    } on Object catch (error) {
      if (stale()) return;
      if (error is _PaneOpenFailure) {
        _fail(session, error.message, siteError: error.siteError);
      } else {
        // A stranger is a dart/engine diagnostic, not a sentence for the
        // wall: the pane takes the generic failure word and the detail stays
        // in the log where a reader can find it.
        appLog
            .forCategory('multiview')
            .warning('pane open threw', fields: {'identity': session.identity, 'error': '$error'});
        _fail(session, null);
      }
    }
  }

  /// The qualities' plan for [quality]; the site's own words when it fails.
  Future<List<LivePlayLine>> _linesOf(_PaneSession session, LivePlayQuality? quality) async {
    final room = session.room;
    final capability = session.capability;
    if (room == null || capability == null) throw const _PaneOpenFailure('the pane holds no room');
    final answer = await capability.getLines(room: room, quality: quality);
    final lines = answer.fold((error) => throw _PaneOpenFailure(error.message, error), (lines) => lines);
    final site = ref.read(sitesProvider).getById(room.ref.platform);
    if (site == null || site.runtimeInfo.ingest == null || lines.isEmpty) return lines;
    final ingest = await startLiveIngest(
      proxyRoute: () => ref.read(appProxyRouteProvider),
      site: site,
      line: lines.first,
    );
    if (ingest == null) return lines;
    if (session.disposed) {
      await ingest.close();
      return lines;
    }
    final previous = session.ingest;
    session.ingest = ingest;
    unawaited(previous?.close() ?? Future<void>.value());
    return [ingestedLine(lines.first, ingest.inputUri), ...lines.skip(1)];
  }

  /// Fresh URLs for the plan the pane is on now; a recovery or an engine
  /// fallback calls back here, so a quality switch moves the seam with it.
  Future<List<LivePlayLine>> _refreshLines(_PaneSession session) async {
    try {
      return await _linesOf(session, session.quality);
    } on Object {
      return const [];
    }
  }

  void _wire(_PaneSession session, LivePlaybackController playback) {
    session.handles = playback.onHandleChanged.listen(
      (handle) {
        if (session.disposed) return;
        session
          ..handle = handle
          ..stage = MultiviewPaneStage.playing
          ..error = null
          // A pane that plays again has spent whatever verdict its failure
          // carried; the engine's recovery owns the next word.
          ..failure = null
          ..siteError = null;
        unawaited(_applyAudio(session));
        unawaited(_applyEngineOptions(session));
        _publish();
      },
      onError: (Object _) {
        // A handle stream that dies would strand the pane on its last staged
        // word for the rest of the wall (the room's own wiring's rule).
      },
    );
    session.states = playback.onStateChanged.listen(
      (state) {
        if (session.disposed) return;
        session
          ..coreState = state
          ..paused = state.playback == PlayerPlaybackState.paused
          ..lineIndex = playback.sourceIndex;
        _publish();
      },
      onError: (Object _) {
        // A state stream that dies would freeze the pane's transport word and
        // line chip on their last read for the rest of the wall (the room's
        // own wiring's rule).
      },
    );
    session.failures = playback.onError.listen(
      (failure) {
        if (session.disposed) return;
        session.failure = failure;
        _fail(session, failure.message ?? failure.code.name);
      },
      onError: (Object _) {
        // A failure stream that dies would retire the pane's failure voice
        // for the rest of the wall (the room's own wiring's rule).
      },
    );
  }

  /// The room behind [identity], fetched from its site when the follows do
  /// not hold it (a pane keeps its room after an unfollow).
  Future<LiveRoom> _roomOf(String identity) async {
    final at = identity.indexOf(':');
    if (at < 0) throw const _PaneOpenFailure('the pane holds no room');
    final platform = identity.substring(0, at);
    final roomId = identity.substring(at + 1);
    final provider = ref.read(sitesProvider).getById(platform)?.capability<LiveRoomProvider>();
    if (provider == null) throw _PaneOpenFailure('no site for "$platform"');
    final answer = await provider.getRoom(roomId);
    final room = answer.fold((error) => throw _PaneOpenFailure(error.message, error), (room) => room);
    return room;
  }

  /// The pane's follow-walking scheduler (「当前房间不可看时自动换到下一个
  /// 关注」), one per pane over the wall's shared reservations. A switch
  /// writes the wall's slot: the arrangement controller is the pane's own
  /// room verb, and the saved document re-opens the pane through [_sync]
  /// the way a viewer-made change does.
  void _attachAutoSwitch(_PaneSession session) {
    session.autoSwitch = AutoRoomSwitch(
      enabled: () => ref.read(autoRoomSwitchProvider),
      followsOf: () => ref.read(followsProvider).rooms,
      isFollowed: (candidate) =>
          ref.read(followsProvider).rooms.any((room) => room.ref.identityKey == candidate.ref.identityKey),
      lookupRoom: _lookupAutoSwitchCandidate,
      onSwitch: (next) {
        if (_sessionOf(session.slot) != session) return;
        unawaited(_autoSwitchAssign(session.slot, next));
      },
      onRefresh: () => _refreshPaneRoom(session),
      maySwitch: () => _active && _sessions.contains(session),
      group: _autoSwitchGroup,
    );
  }

  /// The auto switch's wall write, through the same failure door every other
  /// wall write uses: the page's gate is widget-side, and this verb fires
  /// from the scheduler — a refused store put would otherwise vanish into
  /// the zone while the pane silently keeps the old room.
  Future<void> _autoSwitchAssign(int slot, LiveRoom next) async {
    try {
      await ref.read(multiviewProvider.notifier).assign(slot, next);
    } on Object catch (error) {
      appLog
          .forCategory('multiview')
          .warning('auto switch wall assign failed', fields: {'slot': '$slot', 'error': '$error'});
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        showDsToast(context: context, title: t.multiview.wallSaveFailed, status: DsStatus.danger);
      }
    }
  }

  /// Reads the platform's current detail for a candidate; a failed or
  /// missing answer is null — an unconfirmed candidate is not a room to open.
  Future<LiveRoom?> _lookupAutoSwitchCandidate(LiveRoom candidate) async {
    final capability = ref.read(sitesProvider).getById(candidate.ref.platform)?.capability<LiveRoomProvider>();
    if (capability == null) return null;
    final answer = await capability.getRoom(candidate.ref.roomId);
    return answer.fold<LiveRoom?>((_) => null, (room) => room);
  }

  /// The pane's own re-read before the round walks away: what the platform
  /// now says about this room merges into the pane's room when it says the
  /// broadcast is over, so the verdict rests on a fresh status instead of
  /// the stale card the pane opened from.
  Future<void> _refreshPaneRoom(_PaneSession session) async {
    final room = session.room;
    final provider = room == null
        ? null
        : ref.read(sitesProvider).getById(room.ref.platform)?.capability<LiveRoomProvider>();
    if (room == null || provider == null) return;
    try {
      final answer = await provider.getRoom(room.ref.roomId).timeout(const Duration(seconds: 10));
      final detail = answer.fold<LiveRoom?>((_) => null, (fresh) => fresh);
      if (session.disposed || session.room?.ref != room.ref) return;
      if (detail == null || !detail.broadcast.isExplicitlyOfflineNow) return;
      session.room = room.mergedWith(detail);
      _publish();
    } on Object {
      // Failed confirmation is not evidence that a broadcast ended.
    }
  }

  /// Feeds the pane's scheduler: the room the pane holds, the engine's own
  /// playback state, whether the pane is still opening or switching, and the
  /// typed verdicts the failure stage carries.
  void _syncPaneAutoSwitch(_PaneSession session) {
    final switcher = session.autoSwitch;
    final room = session.room;
    if (switcher == null || room == null) return;
    final playback = session.coreState ?? PlayerCoreState.idle;
    switcher.update(
      room: room,
      playback: playback,
      resolving: session.stage == MultiviewPaneStage.opening || session.switching,
      unavailable: _paneUnavailable(session),
      failure: playback.hasError ? session.failure : null,
    );
  }

  /// Whether a failed pane's failure is the room's own verdict: the pane
  /// knows the room's broadcast state (a pending one could still be the
  /// network's), no transport kind is to blame, and — when the failure came
  /// from a site ask — the answer is one the platform actually stated.
  bool _paneUnavailable(_PaneSession session) {
    if (session.stage != MultiviewPaneStage.failed) return false;
    final room = session.room;
    if (room == null || room.broadcast.isPending) return false;
    if (session.failure?.isNetworkRelated ?? false) return false;
    final error = session.siteError;
    if (error != null) return liveSiteErrorWarrantsSwitch(error);
    return true;
  }

  /// The viewer's preferred tier at an exact label, or the nearest tier by
  /// position when the room spells them differently.
  LivePlayQuality? _pickQuality(List<LivePlayQuality> qualities, {bool small = false}) {
    if (qualities.isEmpty) return null;
    final settings = ref.read(playbackSettingsProvider);
    final cellular = ref.read(networkTypeProvider.notifier).usesCellular;
    final tier = small
        ? kPreferredResolutionChoices.last
        : cellular
        ? settings.preferredQualityCellular
        : settings.preferredQuality;
    final index = preferredQualityIndex(qualities.map((quality) => quality.label), tier);
    return qualities[index];
  }

  /// Keeps the selection on a pane that still holds a room.
  void _ensureSelection() {
    final assigned = _sessions.map((session) => session.slot);
    if (_selected != null && assigned.contains(_selected)) return;
    _selected = _sessions.isEmpty ? null : _sessions.map((session) => session.slot).reduce((a, b) => a < b ? a : b);
    _applyFocus();
  }

  /// One pane's session by slot, or null when it holds no room.
  _PaneSession? _sessionOf(int slot) => _sessions.where((session) => session.slot == slot).firstOrNull;

  /// Whether [session]'s sound is the one on the wall: the selected pane's,
  /// unless every pane or the app-wide mute silences the wall.
  bool _audible(_PaneSession session) => !_allMuted && !_globalMuted && session.slot == _selected;

  /// Applies the focus to every pane: the selected one is audible, the rest
  /// are muted.
  void _applyFocus() {
    for (final session in _sessions) {
      unawaited(_applyAudio(session));
    }
  }

  /// Hands [session]'s engine its volume and mute state; both are re-applied
  /// whenever the pane gets a fresh handle (a line switch, a recovery) or the
  /// focus moves.
  Future<void> _applyAudio(_PaneSession session) async {
    final handle = session.handle;
    if (handle == null) return;
    try {
      await handle.setVolume(session.volume);
      await handle.setMute(muted: !_audible(session));
    } on Object {
      // A pane the engine refused to mute is not a playback failure.
    }
  }

  /// Lightweight engine options for multi-pane walls: keeps each pane's memory
  /// budget bounded (10–16 MiB) so 4–9 concurrent streams stay smooth.
  List<EngineOption> _storedEngineOptions() {
    final activePanes = ref.read(multiviewProvider).slots.whereType<String>().length;
    return playerLightweightEngineOptions(
      hardwareDecoding: ref.read(playbackSettingsProvider).hardwareDecoding,
      tuning: ref.read(playerTuningProvider),
      proxy: ref.read(playerProxyProvider),
      maxBytes: activePanes >= 5 ? 10 * 1024 * 1024 : 16 * 1024 * 1024,
      maxBackBytes: activePanes >= 5 ? 1 * 1024 * 1024 : 2 * 1024 * 1024,
    );
  }

  /// Pushes the stored options into every playing pane when the proxy or the
  /// hardware-decoding switch changes; the walls' next open uses the same
  /// list.
  void _applyStoredEngineOptions() {
    final options = _storedEngineOptions();
    for (final session in _sessions) {
      final playback = session.playback;
      if (playback != null) unawaited(playback.updateEngineOptions(options));
    }
  }

  /// A custom-output or driver change reaches every running pane: the stored
  /// options feed each pane's next line, each handle gets them now, and a
  /// changed video/audio output rebuilds that pane's render context in place.
  Future<void> _applyTuning(PlayerTuning? previous, PlayerTuning next) async {
    final options = _storedEngineOptions();
    final rebuild = previous != null && playerOutputChanged(previous, next);
    final transition = previous == null ? const <EngineOption>[] : playerPresetTransitionOptions(previous, next);
    for (final session in [..._sessions]) {
      final playback = session.playback;
      if (playback != null) unawaited(playback.updateEngineOptions(options));
      final handle = session.handle;
      if (handle == null) continue;
      try {
        await handle.applyEngineOptions(<EngineOption>[...options, ...transition]);
        if (rebuild) await handle.rebuildEngine(reason: 'video output settings changed');
      } on Object {
        // A pane the engine refused an option is not a playback failure.
      }
    }
  }

  /// Gives a fresh handle the same stored options; a line switch, engine
  /// fallback or recovery must not keep an old decoder or route.
  Future<void> _applyEngineOptions(_PaneSession session) async {
    final handle = session.handle;
    if (handle == null) return;
    try {
      await handle.applyEngineOptions(_storedEngineOptions());
    } on Object {
      // A pane the engine refused an option is not a playback failure.
    }
  }

  void _fail(_PaneSession session, String? message, {LiveSiteError? siteError}) {
    session
      ..stage = MultiviewPaneStage.failed
      ..error = message
      ..siteError = siteError;
    _publish();
  }

  void _release(_PaneSession session) {
    if (session.disposed) return;
    session.disposed = true;
    session.epoch++;
    session.autoSwitch?.dispose();
    session.autoSwitch = null;
    unawaited(session.handles?.cancel() ?? Future<void>.value());
    unawaited(session.states?.cancel() ?? Future<void>.value());
    unawaited(session.failures?.cancel() ?? Future<void>.value());
    session
      ..handles = null
      ..states = null
      ..failures = null;
    final handle = session.handle;
    if (handle != null) unawaited(silencePlayer(handle));
    unawaited(session.playback?.dispose() ?? Future<void>.value());
    final ingest = session.ingest;
    session
      ..playback = null
      ..handle = null
      ..ingest = null;
    unawaited(ingest?.close() ?? Future<void>.value());
    _sessions.remove(session);
  }

  void _releaseAll() {
    [..._sessions].forEach(_release);
  }

  void _publish() {
    // The panes' schedulers read the wall through this one seam, so every
    // change the page can see is a change they can act on.
    [..._sessions].forEach(_syncPaneAutoSwitch);
    state = (
      active: _active,
      allMuted: _allMuted,
      selected: _selected,
      autoLowQuality: _autoLowQuality,
      pendingRestore:
          _active &&
          !_restoreDecided &&
          _sessions.isEmpty &&
          ref.read(multiviewProvider).slots.any((slot) => slot != null),
      panes: {
        for (final session in _sessions)
          session.slot: (
            slot: session.slot,
            identity: session.identity,
            room: session.room,
            stage: session.stage,
            handle: session.handle,
            error: session.error,
            siteMessage: session.siteError?.message,
            qualities: session.qualities,
            quality: session.quality,
            switching: session.switching,
            lines: session.lines,
            lineIndex: session.lineIndex,
            paused: session.paused,
            volume: session.volume,
            audible: _audible(session),
          ),
      },
    );
  }
}

/// One pane's session holder: the mutable facts the controller changes and
/// the page reads through [MultiviewPlaybackState].
final class _PaneSession {
  _PaneSession({required this.slot, required this.identity, this.volume = 1});

  final int slot;
  final String identity;
  LiveRoom? room;
  LivePlaybackProvider? capability;
  MultiviewPaneStage stage = MultiviewPaneStage.opening;
  PlayerHandle? handle;
  String? error;

  /// The follow-walking scheduler this pane feeds (see
  /// [MultiviewPlaybackController._attachAutoSwitch]); null never after
  /// creation, disposed in release.
  AutoRoomSwitch? autoSwitch;

  /// The engine's latest playback state, the scheduler's playback input.
  PlayerCoreState? coreState;

  /// The engine's classification of the failure it gave up on, and the
  /// typed site failure the open died on: the scheduler's verdict inputs.
  PlayerFailure? failure;
  LiveSiteError? siteError;
  List<LivePlayQuality> qualities = const [];
  LivePlayQuality? quality;
  bool switching = false;
  List<LivePlayLine> lines = const [];
  int lineIndex = 0;
  bool paused = false;
  double volume;
  LivePlaybackController? playback;

  /// The ingest relay this pane's lines play through, when the site needs one.
  LiveIngestSession? ingest;
  // Cancelled in _release.
  // ignore: cancel_subscriptions
  StreamSubscription<PlayerHandle>? handles;
  // Cancelled in _release.
  // ignore: cancel_subscriptions
  StreamSubscription<PlayerCoreState>? states;
  // Cancelled in _release.
  // ignore: cancel_subscriptions
  StreamSubscription<PlayerFailure>? failures;
  int epoch = 0;
  bool disposed = false;
}

/// Why a pane could not open, with the site's own words when it has them.
final class _PaneOpenFailure implements Exception {
  const _PaneOpenFailure(this.message, [this.siteError]);

  final String message;

  /// The typed site failure behind [message], when the ask produced one:
  /// what the follow-walking scheduler reads to tell a verdict about the
  /// room from a transport blink.
  final LiveSiteError? siteError;
}

/// The wall's playback sessions.
final multiviewPlaybackProvider = NotifierProvider<MultiviewPlaybackController, MultiviewPlaybackState>(
  MultiviewPlaybackController.new,
  dependencies: [playerKernelProvider],
);

/// The wall's structural playback projection.
final multiviewPlaybackShellProvider = Provider<MultiviewPlaybackShell>((ref) {
  return ref.watch(
    multiviewPlaybackProvider.select(
      (playback) => MultiviewPlaybackShell(
        selected: playback.selected,
        allMuted: playback.allMuted,
        rooms: {for (final pane in playback.panes.entries) pane.key: pane.value.room},
      ),
    ),
  );
}, dependencies: [multiviewPlaybackProvider]);

/// One pane's complete playback, subscribed by that pane alone.
final ProviderFamily<MultiviewPanePlayback?, int> multiviewPanePlaybackProvider = Provider.family(
  (ref, slot) => ref.watch(multiviewPlaybackProvider).panes[slot],
  dependencies: [multiviewPlaybackProvider],
);
