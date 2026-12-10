import 'package:live_storage/live_storage.dart' show StoragePrefs;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'danmaku_show_gifts_provider.g.dart';

/// Whether the platform's valuable gifts fly over the picture (the
/// reference's `danmakuShowGifts`). Off by default; separate from the chat
/// list's gift switch.
const String kDanmakuShowGiftsKey = 'danmaku.showGifts';

/// Owns the flying-gift switch.
@Riverpod(keepAlive: true, name: 'danmakuShowGiftsProvider')
final class DanmakuShowGiftsController extends _$DanmakuShowGiftsController {
  @override
  bool build() {
    try {
      return StoragePrefs.getBool(kDanmakuShowGiftsKey) ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> set({required bool value}) async {
    state = value;
    try {
      await StoragePrefs.setBool(kDanmakuShowGiftsKey, value);
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}
