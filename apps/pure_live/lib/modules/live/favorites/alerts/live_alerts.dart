import 'dart:async' show Timer, unawaited;
import 'dart:io' show File;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_sites/live_sites.dart';
import 'package:path/path.dart' as p;
import 'package:pure_live/app/app.dart';
import 'package:pure_live/features/settings/settings.dart';
import 'package:pure_live/l10n/translations.dart';
import 'package:pure_live/modules/live/favorites/alerts/live_alert_background.dart'
    show kLiveAlertPostTimeout, scheduleLiveAlertCheck;
import 'package:pure_live/modules/live/favorites/alerts/live_alert_events.dart'
    show LiveAlertObserver, liveAlertObserver;
import 'package:pure_live/modules/live/favorites/alerts/live_alert_watch.dart'
    show LiveAlertRoom, LiveAlertTexts, LiveAlertWatch, LiveAlertWatchFile, liveAlertBodyOf, writeLiveAlertWatch;
import 'package:pure_live/modules/live/favorites/repository/follow_repository.dart' show followsProvider;
import 'package:pure_live/modules/live/favorites/tags/follow_tags.dart' show FollowTag, followTagsProvider;
import 'package:pure_live/shared/shared.dart';

/// Tells which rooms began a broadcast, once per broadcast.
///
/// The first state seen of a room is only remembered: the app's start, a new
/// follow or a just-enabled switch is not news. A room is new on air when it
/// is live now and was last seen off air — unless it is the same broadcast
/// (the start time within [sameStartTolerance], or back within
/// [reconnectWindow] of going off) — or its start time moved on while it was
/// live. A failed request is no evidence and changes nothing.
final class LiveAlertTracker {
  /// Creates the tracker; [now] is the clock (tests).
  LiveAlertTracker({DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// A room back on air this soon after going off is the same broadcast
  /// reconnecting.
  static const Duration reconnectWindow = Duration(minutes: 15);

  /// Start times this close are the same broadcast (platforms round them).
  static const Duration sameStartTolerance = Duration(minutes: 2);

  final DateTime Function() _now;
  final Map<String, _Seen> _seen = {};

  /// Takes the states of [rooms]; returns those that began a broadcast
  /// (none when [quiet]).
  List<LiveRoom> observe(Iterable<LiveRoom> rooms, {bool quiet = false}) {
    final now = _now();
    final started = <LiveRoom>[];
    for (final room in rooms) {
      final status = room.broadcast.effectiveLiveStatus;
      if (status == LiveStatus.unknown) continue;
      final live = status == LiveStatus.live;
      final key = room.ref.identityKey;
      final seen = _seen[key];
      if (seen == null) {
        _seen[key] = _Seen(live: live, startedAt: live ? room.broadcast.startedAt : null, seenAt: now);
        continue;
      }
      seen.seenAt = now;
      if (!live) {
        if (seen.live) {
          seen
            ..live = false
            ..endedAt = now;
        }
        continue;
      }
      final isNew = seen.live ? _restarted(seen.startedAt, room.broadcast.startedAt) : !_sameBroadcast(seen, room, now);
      seen.live = true;
      if (isNew) {
        seen
          ..startedAt = room.broadcast.startedAt
          ..endedAt = null;
        if (!quiet) started.add(room);
      } else {
        // The same broadcast by the reconnect window can still carry a new
        // start time (the platform restarted its clock at the resume).
        // Adopting it keeps the next check's `_restarted` honest: the old
        // start would age past the window and re-announce a broadcast this
        // window already chose to stay quiet about. The ended moment goes
        // with it — the drop is history once the room is back.
        seen
          ..startedAt = room.broadcast.startedAt ?? seen.startedAt
          ..endedAt = null;
      }
    }
    return started;
  }

  /// Forgets every room (the switch turned off: turning it on starts over).
  void forget() => _seen.clear();

  /// Drops every room outside [keys]: a room the viewer unfollowed (or one
  /// a narrowed tag scope excludes) must not ride the shared watch file —
  /// and every later [adopt] that reads it — forever.
  void retain(Set<String> keys) {
    _seen.removeWhere((key, _) => !keys.contains(key));
  }

  /// What is known of each room (identity key → state), for the background
  /// check, which carries on from it and hands its own back.
  Map<String, LiveAlertSeen> get states => {
    for (final MapEntry(:key, :value) in _seen.entries)
      key: (live: value.live, startedAt: value.startedAt, endedAt: value.endedAt, seenAt: value.seenAt),
  };

  /// Takes [states] where they are newer than what is known: a broadcast
  /// the background check already told of is not told again here.
  void adopt(Map<String, LiveAlertSeen> states) {
    for (final MapEntry(:key, :value) in states.entries) {
      final known = _seen[key];
      if (known != null && !value.seenAt.isAfter(known.seenAt)) continue;
      _seen[key] = _Seen(live: value.live, startedAt: value.startedAt, seenAt: value.seenAt)..endedAt = value.endedAt;
    }
  }

  bool _sameBroadcast(_Seen seen, LiveRoom room, DateTime now) {
    final before = seen.startedAt;
    final start = room.broadcast.startedAt;
    if (before != null && start != null && start.difference(before).abs() <= sameStartTolerance) return true;
    final ended = seen.endedAt;
    return ended != null && now.difference(ended) < reconnectWindow;
  }

  static bool _restarted(DateTime? before, DateTime? now) =>
      before != null && now != null && now.difference(before) > reconnectWindow;
}

final class _Seen {
  _Seen({required this.live, required this.seenAt, this.startedAt});

  bool live;
  DateTime? startedAt;
  DateTime? endedAt;

  /// Never null in fact: every construction passes a real moment (the
  /// field only answers "when did we see this"), so the newer-than check
  /// compares moments, not presence.
  DateTime seenAt;
}

/// One room's last known state, shared with the background check
/// ([LiveAlertTracker.states]).
typedef LiveAlertSeen = ({bool live, DateTime? startedAt, DateTime? endedAt, DateTime seenAt});

/// The follows "开播提醒" covers: every follow, or with tags chosen those
/// carrying one of them. A chosen tag that no longer exists does not count;
/// with none left it is every follow again (what the settings show too).
List<LiveRoom> liveAlertRooms(List<LiveRoom> follows, {required List<String> chosen, required List<FollowTag> tags}) {
  final existing = {for (final tag in tags) tag.id};
  final wanted = {
    for (final id in chosen)
      if (existing.contains(id)) id,
  };
  if (wanted.isEmpty) return follows;
  return [
    for (final room in follows)
      if (room.local.tagIds.any(wanted.contains)) room,
  ];
}

/// Runs the live alerts in the primary window while the app is open: checks
/// the covered follows at start and every [kLiveAlertCheckInterval], on
/// resume, and once when the follows first open. A check merges what it
/// fetched into the follows store, so the favorites page shares the fresh
/// states; only broadcasts that began since the last check notify.
final class LiveAlertWatcher extends ConsumerStatefulWidget {
  /// Watches while [child] is mounted.
  const LiveAlertWatcher({required this.child, super.key});

  /// The app below the watcher.
  final Widget child;

  @override
  ConsumerState<LiveAlertWatcher> createState() => _LiveAlertWatcherState();
}

final class _LiveAlertWatcherState extends ConsumerState<LiveAlertWatcher> with WidgetsBindingObserver {
  final LiveAlertTracker _tracker = LiveAlertTracker();
  Timer? _timer;
  bool _seeded = false;
  bool _checking = false;

  /// A quiet pass asked while another check ran: the tag change behind it
  /// must reach the watch file, not sit stale until the next interval, so
  /// the in-flight pass's finally re-arms it once.
  bool _pendingQuietCheck = false;

  /// Whether this enabled stretch has asked for the notification
  /// permission: the ask belongs to the moment alerts become relevant
  /// (the helper's own contract) — once per arm at the start, and once at
  /// every off→on edge — not to every resume, where a denied ask would
  /// nag the viewer each time the app came back.
  bool _permissionAsked = false;
  late final LiveAlertTapHandler _tapHandler = _openAlertedRoom;
  late final LiveAlertObserver _refreshObserver = _observeRefresh;

  /// The scope's container, read through the element once while it is active.
  /// Lifecycle callbacks can run after the element is deactivated, where an
  /// ancestor lookup through [ref] is refused.
  ProviderContainer? _container;
  late Translations _translations;

  bool get _primary => _container?.read(isPrimaryWindowProvider) ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The seams are the primary window's alone (see liveAlertEvents' and
    // pure_live_app's unbind rules): a pop-out room window mounts this
    // watcher too, and an unconditional bind would replace the primary's
    // observer with one that no-ops on !_primary — losing refresh passes —
    // and its dispose would then null the primary's bindings for good.
    if (ref.read(isPrimaryWindowProvider)) {
      liveAlertTapHandler = _tapHandler;
      liveAlertObserver = _refreshObserver;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _arm());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _container = ProviderScope.containerOf(context, listen: false);
    _translations = context.t;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (liveAlertTapHandler == _tapHandler) liveAlertTapHandler = null;
    if (identical(liveAlertObserver, _refreshObserver)) liveAlertObserver = null;
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only resume re-arms; paused/hidden leave the clock running on
    // purpose: a window parked in the tray is exactly who these alerts
    // are for, and on a phone the frozen process hands over to the
    // Workmanager check (the watch file de-duplicates the two).
    if (state == AppLifecycleState.resumed) _arm(checkNow: _seeded);
  }

  void _arm({bool checkNow = false}) {
    final container = _container;
    if (!mounted || container == null || !_primary) return;
    final settings = container.read(liveAlertSettingsProvider);
    if (!settings.enabled) {
      _timer?.cancel();
      _timer = null;
      _seeded = false;
      _permissionAsked = false;
      _tracker.forget();
      final file = _watchFile();
      if (file != null) unawaited(file.clear());
      unawaited(scheduleLiveAlertCheck(on: false, filePath: ''));
      return;
    }
    if (!_permissionAsked) {
      _permissionAsked = true;
      unawaited(requestUserNotificationPermission());
    }
    // The background check carries the same schedule the app keeps: the
    // system runs it while the app is frozen or gone.
    final file = _watchFile();
    if (file != null) unawaited(scheduleLiveAlertCheck(on: true, filePath: file.file.path));
    _timer ??= Timer.periodic(kLiveAlertCheckInterval, (_) => unawaited(_check(quiet: false)));
    if (!_seeded || checkNow) unawaited(_check(quiet: !_seeded));
  }

  Future<void> _check({required bool quiet}) async {
    final container = _container;
    if (!mounted || container == null || !_primary) return;
    if (_checking) {
      // A timed pass skipped under an in-flight one costs nothing — the next
      // tick covers it. A scope-only pass does not: its tag change would sit
      // out a whole interval on the shared file, so the finally re-arms it.
      if (quiet) _pendingQuietCheck = true;
      return;
    }
    final settings = container.read(liveAlertSettingsProvider);
    if (!settings.enabled) return;
    final follows = container.read(followsProvider);
    if (!follows.ready) return;
    if (follows.rooms.isEmpty) {
      // The store is open and holds nothing: an empty watch file is what
      // stops the background check from reminding rooms the viewer just
      // unfollowed. A store still loading must not clear the file, so only
      // the empty case writes.
      unawaited(_writeWatch(covered: const []));
      return;
    }
    final covered = liveAlertRooms(follows.rooms, chosen: settings.tagIds, tags: container.read(followTagsProvider));
    if (covered.isEmpty) {
      _seeded = true;
      // The scope narrowed to nothing (a chosen tag no room carries any
      // more): the same empty file, for the same reason the quiet branch
      // below lays one down.
      unawaited(_writeWatch(covered: const []));
      return;
    }
    _checking = true;
    try {
      // A pass the background check ran while the app was frozen left its
      // findings in the file: take them in before asking, so a broadcast it
      // already told of is not told again here (the adopt takes the newer
      // states only, so this never walks the tracker back).
      final watch = await _watchFile()?.read();
      if (watch != null) _tracker.adopt(watch.states);
      final fresh = await container.read(followsProvider.notifier).fetchLiveStates(covered);
      if (!mounted || !container.read(liveAlertSettingsProvider).enabled) return;
      final started = _tracker.observe(fresh, quiet: quiet || !_seeded);
      _seeded = true;
      if (quiet) {
        // A scope-only pass (a tag change) still lays the watch file down:
        // the background check reads the covered rooms from it, and an app
        // frozen right after the scope changed must not leave it reminding
        // rooms the viewer just excluded.
        unawaited(_writeWatch(covered: covered));
        return;
      }
      // `started` comes from `fetchLiveStates(covered)`, so every entry is
      // inside the covered set already — the keys filter the refresh pass's
      // observer needs has nothing to do here.
      for (final room in started) {
        await _post(room);
      }
      unawaited(_writeWatch(covered: covered));
    } on Object catch (error) {
      // Riding in unawaited, a death whole (the store write refused) would
      // vanish into the zone with no line at all — the refresh pass's
      // counterpart toasts; this one just logs.
      appLog.forCategory('live-alerts').warning('live alert check failed', fields: {'error': '$error'});
    } finally {
      _checking = false;
      if (_pendingQuietCheck) {
        _pendingQuietCheck = false;
        unawaited(_check(quiet: true));
      }
    }
  }

  /// The state file the background check shares, in the app's data area.
  LiveAlertWatchFile? _watchFile() {
    final container = _container;
    if (container == null) return null;
    try {
      return LiveAlertWatchFile(File(p.join(container.read(appPathsProvider).data.path, LiveAlertWatchFile.name)));
    } on Object {
      return null;
    }
  }

  /// The words the notification carries, written with their placeholders so
  /// the background check fills them in the app's language at write time.
  LiveAlertTexts? _texts() {
    try {
      final t = context.t;
      return (
        bodyTemplate: t.settings.liveAlertNotificationBody(platform: '{platform}', name: '{name}'),
        fallbackTemplate: t.settings.liveAlertFallbackTitle(platform: '{platform}', roomId: '{roomId}'),
      );
    } on Object {
      return null;
    }
  }

  /// Lays the shared state down: the covered follows, what the tracker has
  /// seen, and the words. The background check skips while this file says
  /// the app is current, and merges what it learns into what is here. A
  /// failed write is the file's own logged refusal, not this catch's — the
  /// file is a courtesy to the frozen app, and the background check's next
  /// pass repairs what is missed.
  Future<void> _writeWatch({required List<LiveRoom> covered}) async {
    try {
      await _writeWatchNow(covered: covered);
    } on Object {
      // Covers only the read-only steps before the write (a provider read,
      // the paths); the write itself logs its refusal (the file's own rule).
    }
  }

  Future<void> _writeWatchNow({required List<LiveRoom> covered}) async {
    final file = _watchFile();
    final texts = _texts();
    if (file == null || texts == null) return;
    // The tracker prunes to the coverage the write carries: an unfollowed
    // room's state line would otherwise ride every later write and adopt
    // for good (the file's own rooms are the only record of what lives).
    _tracker.retain({for (final room in covered) room.ref.identityKey});
    final sites = _container?.read(sitesProvider);
    final rows = [
      for (final room in covered)
        LiveAlertRoom(
          platform: room.ref.platform,
          roomId: room.ref.roomId,
          name: room.anchor?.name ?? '',
          platformLabel: sites == null
              ? room.ref.platform
              : (sites.getById(room.ref.platform) == null
                    ? room.ref.platform
                    : localizedSiteName(sites.getById(room.ref.platform)!)),
        ),
    ];
    writeLiveAlertWatch(
      file,
      LiveAlertWatch(
        rooms: rows,
        states: _tracker.states,
        texts: texts,
        nextCheck: DateTime.now().add(kLiveAlertCheckInterval),
      ),
    );
  }

  /// One follows refresh pass's fresh rooms, from the favorites page's
  /// manual or automatic refresh: the same tracker as the timer, so a
  /// broadcast the pass caught is not announced again by the next check.
  void _observeRefresh(List<LiveRoom> rooms, {required bool quiet}) {
    final container = _container;
    if (!mounted || container == null || !_primary) return;
    final settings = container.read(liveAlertSettingsProvider);
    if (!settings.enabled) {
      _tracker.forget();
      return;
    }
    final started = _tracker.observe(rooms, quiet: quiet || !_seeded);
    _seeded = true;
    // The file's coverage is the whole follow shelf, not the pass's slice:
    // a manual refresh hands the page's visible group and platform over
    // only, and a file narrowed to them leaves the background check blind
    // to the rest — a tag-filtered empty slice would stop it altogether.
    // The tracker's states stay the pass's; the background re-asks whatever
    // rooms it checks. A store not ready keeps the file it has (the timed
    // check's rule) and the scope falls back to the pass's rooms.
    final follows = container.read(followsProvider);
    final covered = liveAlertRooms(
      follows.ready ? follows.rooms : rooms,
      chosen: settings.tagIds,
      tags: container.read(followTagsProvider),
    );
    if (follows.ready) unawaited(_writeWatch(covered: covered));
    if (quiet || started.isEmpty) return;
    final keys = {for (final room in covered) room.ref.identityKey};
    for (final room in started) {
      if (keys.contains(room.ref.identityKey)) unawaited(_post(room));
    }
  }

  /// Posts one room's alert. A refusal from the notification plug-in is a
  /// logged line, not a break in the walk: one room's failure must not
  /// swallow the rooms behind it or the watch file after them (the same
  /// rule the background check posts under).
  Future<void> _post(LiveRoom room) async {
    try {
      if (!mounted) return;
      final site = _container?.read(sitesProvider).getById(room.ref.platform);
      final platform = site == null ? room.ref.platform : localizedSiteName(site);
      final title = room.content.title.trim();
      final posted = await postLiveAlert(
        identityKey: room.ref.identityKey,
        title: title.isEmpty
            ? _translations.settings.liveAlertFallbackTitle(platform: platform, roomId: room.ref.roomId)
            : title,
        // The same fill the background check runs: the streamer's name in,
        // a whole line out when the name is unknown.
        body: liveAlertBodyOf(
          _translations.settings.liveAlertNotificationBody(platform: '{platform}', name: '{name}'),
          name: room.anchor?.name ?? '',
          platformLabel: platform,
        ),
        // Bounded like the site asks behind it: the plug-in call rides the
        // check's `_checking` latch, and one future that never settles would
        // latch every later check out for the session (a timeout throws into
        // the catch below — the same logged-refusal shape a `false` takes).
      ).timeout(kLiveAlertPostTimeout);
      // A `false` is a refusal too (the plug-in disabled): the tracker has
      // already seen this broadcast, so without the line the lost alert has
      // nothing left to say why.
      if (!posted) {
        appLog.forCategory('live-alerts').warning('live alert post refused', fields: {'room': room.ref.identityKey});
      }
    } on Object catch (error) {
      appLog
          .forCategory('live-alerts')
          .warning('live alert post failed', fields: {'room': room.ref.identityKey, 'error': '$error'});
    }
  }

  void _openAlertedRoom(String identityKey) {
    final split = identityKey.indexOf(':');
    if (split <= 0 || split == identityKey.length - 1) return;
    final container = _container;
    if (container == null) return;
    unawaited(
      container
          .read(appRouterProvider)
          .push(
            RoomRoute(platform: identityKey.substring(0, split), roomId: identityKey.substring(split + 1)).location,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(liveAlertSettingsProvider, (previous, next) {
      if (previous?.enabled != next.enabled) {
        _arm();
        return;
      }
      if (previous?.tagIds.join('\u0000') != next.tagIds.join('\u0000')) unawaited(_check(quiet: true));
    });
    ref.listen(followsProvider.select((follows) => follows.ready), (previous, next) {
      if (next) _arm(checkNow: _seeded);
    });
    return widget.child;
  }
}
