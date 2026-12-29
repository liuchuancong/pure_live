import 'dart:async' show unawaited;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'hongguo_home_prefs.g.dart';

/// The home's shape: the immersive feed the official app opens on — one
/// drama filling the window at a time, the official app's own 首页 — or the
/// poster wall the other stations' shelves read by.
enum HongguoHomeForm {
  immersive('immersive'),
  wall('wall');

  HongguoHomeForm(this.wire);

  /// The word the preference store holds.
  final String wire;

  /// The form a stored word names; null for a word never written or one this
  /// build no longer knows, so the page falls back to its own default.
  static HongguoHomeForm? parse(String? wire) => switch (wire) {
    'immersive' => HongguoHomeForm.immersive,
    'wall' => HongguoHomeForm.wall,
    _ => null,
  };
}

const String kHongguoHomeFormPrefsKey = 'hongguo.homeForm';

/// The viewer's choice for the home's shape. Null until they make one, so the
/// page can open on the feed everywhere and on the wall on a TV — the
/// remote's shelf — without writing a default the viewer never picked.
@Riverpod(keepAlive: true, name: 'hongguoHomeFormProvider')
final class HongguoHomeFormController extends _$HongguoHomeFormController {
  @override
  HongguoHomeForm? build() {
    try {
      return HongguoHomeForm.parse(StoragePrefs.getString(kHongguoHomeFormPrefsKey));
    } on Object {
      return null;
    }
  }

  Future<void> set(HongguoHomeForm form) async {
    state = form;
    try {
      unawaited(StoragePrefs.setString(kHongguoHomeFormPrefsKey, form.wire).catchError((Object _) => false));
    } on Object {
      // A closed preference store loses the choice; this session keeps it.
    }
  }
}

/// The rates the station's players offer, fastest first — the order the
/// official app's speed list reads by.
const List<double> kHongguoSpeedChoices = [3.0, 2.5, 2.0, 1.5, 1.25, 1.0, 0.75];

const String kHongguoDefaultSpeedPrefsKey = 'hongguo.defaultSpeed';

/// The speed a newly opened episode plays at — the official app's 默认倍速.
/// The session's own pick (`hongguoSessionSpeedProvider`) starts from it
/// every time.
@Riverpod(keepAlive: true, name: 'hongguoDefaultSpeedProvider')
final class HongguoDefaultSpeedController extends _$HongguoDefaultSpeedController {
  @override
  double build() {
    try {
      final stored = StoragePrefs.getDouble(kHongguoDefaultSpeedPrefsKey);
      return stored != null && kHongguoSpeedChoices.contains(stored) ? stored : 1;
    } on Object {
      return 1;
    }
  }

  Future<void> set(double speed) async {
    if (!kHongguoSpeedChoices.contains(speed)) return;
    state = speed;
    try {
      unawaited(StoragePrefs.setDouble(kHongguoDefaultSpeedPrefsKey, speed).catchError((Object _) => false));
    } on Object {
      // A closed preference store loses the choice; this session keeps it.
    }
  }
}
