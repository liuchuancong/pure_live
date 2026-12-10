import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tv_preferences.g.dart';

/// Whether the TV shell always shows the sidebar's names instead of the
/// icon rail (the reference's `tvMenuAlwaysExpanded`). Off by default.
const String kTvMenuExpandedKey = 'sides.tv.menuAlwaysExpanded';

/// Owns the TV menu switch.
@Riverpod(name: 'tvMenuExpandedProvider')
final class TvMenuExpandedController extends _$TvMenuExpandedController {
  @override
  bool build() {
    try {
      return StoragePrefs.getBool(kTvMenuExpandedKey) ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> set({required bool value}) async {
    state = value;
    try {
      await StoragePrefs.setBool(kTvMenuExpandedKey, value);
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}
