import 'dart:async' show unawaited;

import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'splash_settings_provider.g.dart';

/// Whether the app shows its startup mark before the shell.
///
/// The choice is read at boot, so changing it applies on the next start; the
/// splash overlay is owned by the root and never delays the first frame.
@Riverpod(keepAlive: true, name: 'splashSettingsProvider')

final class SplashSettingsController extends _$SplashSettingsController {
  /// The persisted key.
  static const String prefsKey = 'ui.splash';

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
