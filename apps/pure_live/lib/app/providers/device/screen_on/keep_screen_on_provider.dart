import 'dart:async' show unawaited;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'keep_screen_on_provider.g.dart';

/// Whether a playing room or channel keeps the display awake.
///
/// The reference defaults this on: a live stream is watched, not read, so the
/// OS should not dim during it. The wakelock itself comes from live_device's
/// `ScreenAwakeService`; this controller only owns the preference.
@Riverpod(name: 'keepScreenOnProvider')
final class KeepScreenOnController extends _$KeepScreenOnController {
  /// The persisted key.
  static const String prefsKey = 'playback.keepScreenOn';

  @override
  bool build() {
    try {
      return StoragePrefs.getBool(prefsKey) ?? true;
    } on Object {
      return true;
    }
  }

  /// Stores the choice; players read it before taking the wakelock.
  void setEnabled(bool value) {
    state = value;
    // The write's own failure (a closed store) lands here, not in a zone:
    // a preference; a closed store loses it.
    unawaited(StoragePrefs.setBool(prefsKey, value).catchError((Object _) => false));
  }
}
