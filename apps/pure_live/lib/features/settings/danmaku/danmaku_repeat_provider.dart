import 'dart:async' show StreamSubscription, Timer, unawaited;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:live_storage/live_storage.dart';

/// The repeated-danmaku collapse: whether a burst of identical text from
/// different viewers is reduced to its first message, and for how long the
/// window remembers it.
typedef DanmakuRepeatSettings = ({bool enabled, int windowSeconds});

/// The reference's defaults: off, five seconds.
const DanmakuRepeatSettings _defaults = (enabled: false, windowSeconds: 5);

/// The reference keeps the window inside 1–30 seconds.
const int kDanmakuRepeatWindowMin = 1;
const int kDanmakuRepeatWindowMax = 30;

/// Owns those two choices, persisted under `danmaku.repeat.*`.
final class DanmakuRepeatController extends Notifier<DanmakuRepeatSettings> {
  StreamSubscription<Set<String>>? _subscription;
  Timer? _reload;

  @override
  DanmakuRepeatSettings build() {
    // A second window (or a backup restore) writing the pair directly must
    // refresh this snapshot instead of being overwritten by it on the next
    // flip — the pair transaction would otherwise erase the other window's
    // choice without a trace (the sites display watch keeps the same line).
    _subscription = StoragePrefs.watch().listen(
      (keys) {
        if (!keys.contains('danmaku.repeat.collapse') && !keys.contains('danmaku.repeat.windowSeconds')) return;
        _reload?.cancel();
        _reload = Timer(const Duration(milliseconds: 800), () {
          if (ref.mounted) state = _read();
        });
      },
      onError: (Object _) {
        // A watch stream that dies leaves the pair on its last read; the
        // next write goes through either way.
      },
    );
    ref.onDispose(() {
      unawaited(_subscription?.cancel() ?? Future<void>.value());
      _reload?.cancel();
    });
    return _read();
  }

  DanmakuRepeatSettings _read() {
    try {
      final seconds = StoragePrefs.getInt('danmaku.repeat.windowSeconds');
      return (
        enabled: StoragePrefs.getBool('danmaku.repeat.collapse') ?? _defaults.enabled,
        windowSeconds: (seconds ?? _defaults.windowSeconds).clamp(kDanmakuRepeatWindowMin, kDanmakuRepeatWindowMax),
      );
    } on Object {
      return _defaults;
    }
  }

  /// Flips the collapse, writing through.
  Future<void> setEnabled({required bool value}) => _write((enabled: value, windowSeconds: state.windowSeconds));

  /// Moves the window, writing through.
  Future<void> setWindowSeconds(int value) =>
      _write((enabled: state.enabled, windowSeconds: value.clamp(kDanmakuRepeatWindowMin, kDanmakuRepeatWindowMax)));

  Future<void> _write(DanmakuRepeatSettings next) async {
    state = next;
    try {
      // The pair lands as one transaction: a crash or closed store between
      // two separate writes would leave a half state (the style writer's
      // setPrefs rule).
      await StoragePrefs.setPrefs({
        'danmaku.repeat.collapse': next.enabled,
        'danmaku.repeat.windowSeconds': next.windowSeconds,
      });
    } on Object {
      // A preference; a closed store loses it.
    }
  }
}

/// The repeated-danmaku collapse choice.
final danmakuRepeatProvider = NotifierProvider<DanmakuRepeatController, DanmakuRepeatSettings>(
  DanmakuRepeatController.new,
);
