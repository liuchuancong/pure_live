import 'dart:async' show Stream, StreamController, StreamSubscription, Timer, unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:desen_ui/desen_ui.dart' show DsStatus, showDsToast;
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart' show StoragePrefs;

import 'package:pure_live/app/routing/navigation/root_navigator.dart' show rootNavigatorKey;
import 'package:pure_live/l10n/translations.dart' show t;

/// The preference the module's programme reminders (预约) are kept under.
const String kIptvRemindersKey = 'iptv.reminders';

/// A programme the viewer asked the module to remind them about.
///
/// The reference sets a reminder from the programme guide and switches to the
/// channel when the programme starts; this record is what survives a restart,
/// and the controller below is what turns its start into a moment.
@immutable
final class IptvReminder {
  /// A reminder for [title] on [channelId].
  const IptvReminder({required this.channelId, required this.title, required this.start, required this.stop});

  /// The library's channel id (stable across playlist re-imports).
  final String channelId;

  /// The programme's name, as the guide spells it.
  final String title;

  /// When the programme starts (the moment the reminder fires).
  final DateTime start;

  /// When it stops.
  final DateTime stop;

  /// Whether this is the reminder for the programme that starts at [start]
  /// on [channelId].
  bool isFor(String channelId, DateTime start) => this.channelId == channelId && this.start == start;

  Map<String, Object?> toJson() => {
    'channelId': channelId,
    'title': title,
    'start': start.millisecondsSinceEpoch,
    'stop': stop.millisecondsSinceEpoch,
  };

  static IptvReminder? fromJson(Object? json) {
    if (json is! Map) return null;
    final channelId = json['channelId'];
    final title = json['title'];
    final start = json['start'];
    final stop = json['stop'];
    // A wrong-typed field is this row's fault, not the file's: the row is
    // skipped and the rest of the shelf survives (the outer read's
    // catch-all would drop every reminder for one bad line).
    if (channelId is! String || channelId.isEmpty || start is! num || stop is! num) return null;
    try {
      return IptvReminder(
        channelId: channelId,
        title: title is String ? title : '',
        start: DateTime.fromMillisecondsSinceEpoch(start.toInt()),
        stop: DateTime.fromMillisecondsSinceEpoch(stop.toInt()),
      );
    } on Object {
      return null;
    }
  }
}

/// What setting a reminder did.
enum IptvReminderToggle {
  /// The reminder is now armed.
  set,

  /// The reminder was removed.
  cleared,

  /// The programme has already started; a reminder for it cannot be set.
  refused,

  /// The shelf is full: the cap keeps the armed list and its toast flow
  /// from an unbounded pile.
  capped,
}

/// How many reminders the shelf holds. Past it the newest ask is refused
/// rather than the list growing without end — a reminder nobody can find
/// under a hundred others helps no one.
const int kIptvReminderCap = 100;

/// The viewer's reminders, soonest first.
///
/// A reminder is a moment, so the controller arms one timer for the next one
/// rather than polling: the guide can hold a whole night of them and the app
/// wakes exactly as many times as there are reminders. When one comes due the
/// controller says so — the player switches to the channel, the browser shows
/// the toast — and the record leaves the list, because a reminder that has
/// rung is not one the viewer still needs.
///
/// The shelf follows the store's change stream like the vod shelf: a
/// restored backup writes this key straight into the store, and a
/// controller still holding its pre-restore snapshot would flatten the
/// restored reminders the next time any reminder is armed or cleared.
final class IptvRemindersController extends Notifier<List<IptvReminder>> {
  StreamController<IptvReminder> _fired = StreamController<IptvReminder>.broadcast();
  Timer? _timer;
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;
  bool _disposed = false;

  /// The reminders as they come due, in the order they were armed.
  Stream<IptvReminder> get fired => _fired.stream;

  @override
  List<IptvReminder> build() {
    // Riverpod keeps this notifier across invalidations and runs the
    // previous build's onDispose before every rebuild (the sibling
    // iptv_controller leans on the same semantics), so the latch the
    // dispose set and the stream it closed must both come back here —
    // otherwise the next reminder the viewer arms never rings (`_arm`
    // sees the stale latch), the due sweep stops clearing the shelf, and
    // `_fired.add` would throw into a closed controller. A play page
    // opened before the rebuild still holds the old stream; it reacts
    // again once reopened, while the toast below fires regardless.
    _disposed = false;
    if (_fired.isClosed) {
      _fired = StreamController<IptvReminder>.broadcast();
    }
    ref.onDispose(() {
      _disposed = true;
      _timer?.cancel();
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
      unawaited(_fired.close());
    });
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains(kIptvRemindersKey)) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (_disposed || !ref.mounted) return;
          // The same shape the first build takes: the store is the fact,
          // lapsed entries leave the shelf, the timer re-arms. The
          // announcement pass stays a launch-time affair — a mid-session
          // restore of lapsed reminders leaves with the next save instead.
          final now = DateTime.now();
          final stored = [
            for (final reminder in _readAll())
              if (reminder.start.isAfter(now)) reminder,
          ]..sort((a, b) => a.start.compareTo(b.start));
          state = stored;
          _arm();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the shelf on its last read; the
        // next arm or fire rewrites it either way.
      },
    );
    final now = DateTime.now();
    final storedAll = _readAll();
    final stored = [
      for (final reminder in storedAll)
        if (reminder.start.isAfter(now)) reminder,
    ]..sort((a, b) => a.start.compareTo(b.start));
    // A reminder that came due while the app was closed never rang — the
    // timer only lives while this controller is watched. Saying so once
    // beats dropping the viewer's own ask without a trace.
    final missed = [
      for (final reminder in storedAll)
        if (!reminder.start.isAfter(now)) reminder,
    ];
    unawaited(
      Future<void>.microtask(() {
        _announceMissed(missed);
        // A lapsed reminder has served: the announcement is its trace, so
        // it leaves the store here rather than announcing again at every
        // launch until some other edit happens to write through.
        if (missed.isNotEmpty) unawaited(_save());
        _arm();
      }),
    );
    return stored;
  }

  /// Says the reminders that came due while the app was closed, in one
  /// toast — the programme's name when it was one, the count otherwise.
  void _announceMissed(List<IptvReminder> missed) {
    if (_disposed || missed.isEmpty) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    showDsToast(
      context: context,
      title: missed.length == 1
          ? t.iptv.reminderMissed(title: missed.first.title)
          : t.iptv.reminderMissedMany(count: missed.length),
      status: DsStatus.warning,
    );
  }

  /// Whether the programme starting at [start] on [channelId] already has a
  /// reminder.
  bool contains(String channelId, DateTime start) => state.any((reminder) => reminder.isFor(channelId, start));

  /// Sets a reminder for [reminder], or clears the one that answers it.
  ///
  /// Answers what happened, so the caller's toast says it: a programme that
  /// has already started refuses the reminder rather than silently flipping
  /// to "removed".
  Future<IptvReminderToggle> toggle(IptvReminder reminder) async {
    final exists = contains(reminder.channelId, reminder.start);
    if (exists) {
      state = [
        for (final entry in state)
          if (!entry.isFor(reminder.channelId, reminder.start)) entry,
      ];
    } else {
      if (!reminder.start.isAfter(DateTime.now())) return IptvReminderToggle.refused;
      if (state.length >= kIptvReminderCap) return IptvReminderToggle.capped;
      state = [
        for (final entry in state)
          if (!entry.isFor(reminder.channelId, reminder.start)) entry,
        reminder,
      ]..sort((a, b) => a.start.compareTo(b.start));
    }
    await _save();
    _arm();
    return exists ? IptvReminderToggle.cleared : IptvReminderToggle.set;
  }

  void _arm() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = null;
    final now = DateTime.now();
    final upcoming = [
      for (final reminder in state)
        if (reminder.start.isAfter(now)) reminder,
    ];
    if (upcoming.isEmpty) return;
    upcoming.sort((a, b) => a.start.compareTo(b.start));
    _timer = Timer(upcoming.first.start.difference(now), _fireDue);
  }

  void _fireDue() {
    if (_disposed) return;
    final now = DateTime.now();
    final due = [
      for (final reminder in state)
        if (!reminder.start.isAfter(now)) reminder,
    ];
    if (due.isNotEmpty) {
      state = [
        for (final reminder in state)
          if (reminder.start.isAfter(now)) reminder,
      ];
      unawaited(_save());
      final context = rootNavigatorKey.currentContext;
      for (final reminder in due) {
        _fired.add(reminder);
        if (context != null && context.mounted) {
          showDsToast(
            context: context,
            title: t.iptv.reminderStarted(title: reminder.title),
            status: DsStatus.info,
          );
        }
      }
    }
    _arm();
  }

  Future<void> _save() async {
    try {
      await StoragePrefs.setString(kIptvRemindersKey, jsonEncode([for (final reminder in state) reminder.toJson()]));
    } on Object {
      // A preference; a closed store loses it.
    }
  }

  static List<IptvReminder> _readAll() {
    try {
      final raw = StoragePrefs.getString(kIptvRemindersKey);
      if (raw == null || raw.isEmpty) return const [];
      final json = jsonDecode(raw);
      if (json is! List) return const [];
      // The cap is the shelf's invariant, not just a write-side refusal: a
      // backup restored straight into the store can carry more, and a shelf
      // over the cap would refuse every new reminder for good. The soonest
      // future starts are the ones worth keeping — an expired entry sorts
      // before every future one, so a plain soonest-first cap would let a
      // backup's stale tail crowd the viewer's own restored asks out before
      // the launch-time announcement ever saw them. Past entries only feed
      // that announcement, so they fill the slots the future ones leave open.
      final reminders = [for (final entry in json) ?IptvReminder.fromJson(entry)];
      final now = DateTime.now();
      final future = reminders.where((reminder) => reminder.start.isAfter(now)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      if (future.length >= kIptvReminderCap) return future.sublist(0, kIptvReminderCap);
      final past = reminders.where((reminder) => !reminder.start.isAfter(now)).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return [...future, ...past.take(kIptvReminderCap - future.length)];
    } on Object {
      return const [];
    }
  }
}

/// The module's programme reminders.
final iptvRemindersProvider = NotifierProvider<IptvRemindersController, List<IptvReminder>>(
  IptvRemindersController.new,
);
