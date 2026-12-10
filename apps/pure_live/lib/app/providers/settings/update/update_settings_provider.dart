import 'dart:async' show unawaited;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'update_settings_provider.g.dart';

/// Whether the app checks the release feed once at start.
///
/// The check is silent: its result lands in `versionCheckProvider`, which the
/// About page already renders. A failed automatic check never interrupts the
/// viewer; the About page keeps the manual check available.
@Riverpod(keepAlive: true, name: 'updateSettingsProvider')

final class UpdateSettingsController extends _$UpdateSettingsController {
  /// The persisted key.
  static const String prefsKey = 'updates.autoCheck';

  @override
  bool build() {
    try {
      return StoragePrefs.getBool(prefsKey) ?? true;
    } on Object {
      return true;
    }
  }

  /// Stores the choice.
  void setEnabled(bool value) {
    state = value;
    // The write's own failure (a closed store) lands here, not in a zone:
    // a preference; a closed store loses it.
    unawaited(StoragePrefs.setBool(prefsKey, value).catchError((Object _) => false));
  }
}
